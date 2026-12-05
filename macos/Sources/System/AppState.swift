import Combine
import Foundation
import ServiceManagement

enum InputMode: String {
    case vietnamese = "vi"
    case english = "en"
}

enum ToneStyle: String {
    case old
    case new
}

enum Learning {
    // Escape (keycode 53) with a replacement is the user's explicit signal.
    static func shouldLearn(keycode: UInt16, action: vietkey_action) -> Bool {
        keycode == 53 && action == VIETKEY_REPLACE
    }
}

final class LearnedWords {
    private(set) var words: Set<String>
    private let directory: URL?

    init(directory: URL?) {
        self.directory = directory
        words = directory.map(LearnedWords.load) ?? []
    }

    static func defaultDirectory() -> URL {
        let base = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first ?? URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Rustkey", isDirectory: true)
    }

    var count: Int {
        words.count
    }

    /// False when the word could not be persisted, so the session is a no-op.
    @discardableResult
    func add(_ word: String) -> Bool {
        let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return false
        }
        if words.contains(trimmed) {
            return true
        }
        var updated = words
        updated.insert(trimmed)
        guard save(updated) else {
            return false
        }
        words = updated
        vietkey_add_learned_word(trimmed)
        return true
    }

    /// False when Clear could not make the empty list durable.
    @discardableResult
    func clear() -> Bool {
        guard let directory else {
            words.removeAll()
            vietkey_clear_learned_words()
            return true
        }
        let url = directory.appendingPathComponent("learned_words.txt")
        if FileManager.default.fileExists(atPath: url.path) {
            do {
                // An empty file loads back as no words, and the atomic replace
                // fails cleanly when the directory is not writable.
                try Data().write(to: url, options: .atomic)
            } catch {
                return false
            }
        }
        words.removeAll()
        vietkey_clear_learned_words()
        return true
    }

    func applyToEngine() {
        for word in words {
            vietkey_add_learned_word(word)
        }
    }

    private func save(_ words: Set<String>) -> Bool {
        guard let directory else {
            return true
        }
        do {
            try FileManager.default.createDirectory(
                at: directory,
                withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o700],
                ofItemAtPath: directory.path
            )
            let url = directory.appendingPathComponent("learned_words.txt")
            let text = words.sorted().joined(separator: "\n") + "\n"
            try Data(text.utf8).write(to: url, options: .atomic)
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: url.path
            )
            return true
        } catch {
            return false
        }
    }

    private static func load(from directory: URL) -> Set<String> {
        let url = directory.appendingPathComponent("learned_words.txt")
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return []
        }
        var words: Set<String> = []
        for line in text.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty || trimmed.unicodeScalars.contains(where: { $0.value < 0x20 }) {
                continue
            }
            words.insert(trimmed)
        }
        return words
    }
}

// The mode for the frontmost app: a remembered choice, else the built-in
// English default for terminals, IDEs and Adobe apps, else the default language.
struct AppModes {
    static let englishBundleIDs: Set<String> = [
        "com.apple.Terminal",
        "com.googlecode.iterm2",
        "dev.warp.Warp-Stable",
        "com.microsoft.VSCode",
        "com.sublimetext.4",
        "com.apple.dt.Xcode",
    ]

    static let englishBundlePrefixes = ["com.adobe.", "com.jetbrains.", "com.todesktop."]

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var defaultMode: InputMode {
        InputMode(rawValue: defaults.string(forKey: "rustkey.inputMode") ?? "") ?? .vietnamese
    }

    func mode(for bundleID: String?) -> InputMode {
        guard let bundleID else {
            return defaultMode
        }
        if let mode = storedModes[bundleID] {
            return mode
        }
        return Self.isEnglishDefault(bundleID) ? .english : defaultMode
    }

    func setMode(_ mode: InputMode, for bundleID: String?) {
        guard let bundleID else {
            setDefaultMode(mode)
            return
        }
        var modes = storedModes
        modes[bundleID] = mode
        defaults.set(modes.mapValues { $0.rawValue }, forKey: "rustkey.appModes")
    }

    func setDefaultMode(_ mode: InputMode) {
        defaults.set(mode.rawValue, forKey: "rustkey.inputMode")
    }

    var remembered: [String: InputMode] {
        storedModes
    }

    func forget(_ bundleID: String) {
        var modes = storedModes
        modes[bundleID] = nil
        defaults.set(modes.mapValues { $0.rawValue }, forKey: "rustkey.appModes")
    }

    func forgetAll() {
        defaults.removeObject(forKey: "rustkey.appModes")
    }

    static func isEnglishDefault(_ bundleID: String) -> Bool {
        englishBundleIDs.contains(bundleID)
            || englishBundlePrefixes.contains { bundleID.hasPrefix($0) }
    }

    private var storedModes: [String: InputMode] {
        let raw = defaults.dictionary(forKey: "rustkey.appModes") ?? [:]
        var modes: [String: InputMode] = [:]
        for (bundle, value) in raw {
            if let text = value as? String, let mode = InputMode(rawValue: text) {
                modes[bundle] = mode
            }
        }
        return modes
    }
}

enum LoginItemStatus: Equatable {
    case enabled
    case needsApproval
    case off
}

enum LoginItemRequest: Equatable {
    case add
    case remove
}

// The system calls as values, so tests never register their own binary.
struct LoginItem {
    var status: () -> LoginItemStatus
    var register: () throws -> Void
    var unregister: () throws -> Void

    static let none = LoginItem(status: { .off }, register: {}, unregister: {})

    static let mainApp = LoginItem(
        status: {
            switch SMAppService.mainApp.status {
            case .enabled: return .enabled
            case .requiresApproval: return .needsApproval
            default: return .off
            }
        },
        register: { try SMAppService.mainApp.register() },
        unregister: { try SMAppService.mainApp.unregister() }
    )

    static func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    // A login item for a copy on the DMG, in Downloads (translocated) or in a
    // build folder would point at a path that goes away.
    static func isInstalled(_ appURL: URL) -> Bool {
        let folder = appURL.deletingLastPathComponent().standardizedFileURL.path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return ["/Applications", home + "/Applications"].contains {
            folder == $0 || folder.hasPrefix($0 + "/")
        }
    }
}

enum InputMethod: String {
    case telex
    case vni
}

struct RememberedApp: Equatable {
    let bundleID: String
    let mode: InputMode
}

/// The interface language: `AppleLanguages` in Rustkey's own preferences domain, as System Settings' per-app list writes it.
enum InterfaceLanguage: CaseIterable {
    case system
    case vietnamese
    case english

    // Only the app's own domain: `UserDefaults.object(forKey:)` falls through to the Mac-wide list.
    init(appleLanguages: Any?) {
        let first = (appleLanguages as? [String])?.first ?? ""
        if first == "vi" || first.hasPrefix("vi-") || first.hasPrefix("vi_") {
            self = .vietnamese
        } else if first == "en" || first.hasPrefix("en-") || first.hasPrefix("en_") {
            self = .english
        } else {
            self = .system
        }
    }

    var appleLanguages: [String]? {
        switch self {
        case .system: return nil
        case .vietnamese: return ["vi"]
        case .english: return ["en"]
        }
    }

    // The language names stay in their own language in both interfaces.
    var title: String {
        switch self {
        case .system: return NSLocalizedString("Follow macOS", comment: "Interface language choice")
        case .vietnamese: return "Tiếng Việt"
        case .english: return "English"
        }
    }

    /// The localization this choice launches in, given the Mac-wide preferred languages.
    func launchLanguage(systemLanguages: [String]) -> String {
        switch self {
        case .vietnamese: return "vi"
        case .english: return "en"
        case .system:
            return Bundle.preferredLocalizations(from: ["en", "vi"], forPreferences: systemLanguages).first ?? "en"
        }
    }
}

struct ShortcutSettings: Equatable {
    var optionZ: Bool
    var globe: Bool
}

final class AppState: ObservableObject {
    @Published private(set) var mode: InputMode
    @Published private(set) var defaultMode: InputMode
    @Published private(set) var toneStyle: ToneStyle
    @Published private(set) var inputMethod: InputMethod = .telex
    @Published private(set) var learnedCount: Int
    @Published private(set) var shortcuts: ShortcutSettings
    @Published private(set) var showMark: Bool
    /// Apps with a language chosen for them, by bundle ID.
    @Published private(set) var rememberedApps: [RememberedApp] = []
    @Published private(set) var launchAtLogin: LoginItemStatus = .off
    /// The request macOS refused last, until it succeeds or the status moves.
    @Published private(set) var loginItemFailure: LoginItemRequest?
    @Published private(set) var interfaceLanguage: InterfaceLanguage
    let loginItemInstalled: Bool
    private let languageDomain: String?
    private let runningLanguage: String
    private(set) var bundleID: String?
    private let defaults: UserDefaults
    private let modes: AppModes
    private let learned: LearnedWords
    private let ownBundleID: String?
    private let loginItem: LoginItem

    init(
        defaults: UserDefaults = .standard,
        ownBundleID: String? = Bundle.main.bundleIdentifier,
        learnedDirectory: URL? = nil,
        loginItem: LoginItem = .none,
        appURL: URL = Bundle.main.bundleURL,
        languageDomain: String? = Bundle.main.bundleIdentifier,
        runningLanguage: String = Bundle.main.preferredLocalizations.first ?? "en"
    ) {
        self.defaults = defaults
        self.languageDomain = languageDomain
        self.runningLanguage = runningLanguage
        interfaceLanguage = InterfaceLanguage(
            appleLanguages: languageDomain.flatMap { UserDefaults.standard.persistentDomain(forName: $0)?["AppleLanguages"] }
        )
        self.ownBundleID = ownBundleID
        modes = AppModes(defaults: defaults)
        learned = LearnedWords(directory: learnedDirectory)
        learnedCount = learned.words.count
        defaultMode = modes.defaultMode
        bundleID = nil
        mode = modes.mode(for: nil)
        toneStyle = ToneStyle(rawValue: defaults.string(forKey: "rustkey.toneStyle") ?? "") ?? .old
        inputMethod = InputMethod(rawValue: defaults.string(forKey: "rustkey.inputMethod") ?? "") ?? .telex
        shortcuts = ShortcutSettings(
            optionZ: defaults.object(forKey: "rustkey.shortcut.optionZ") as? Bool ?? true,
            globe: defaults.object(forKey: "rustkey.shortcut.globe") as? Bool ?? true
        )
        showMark = defaults.object(forKey: "rustkey.showMark") as? Bool ?? true
        rememberedApps = Self.rememberedApps(modes)
        self.loginItem = loginItem
        loginItemInstalled = LoginItem.isInstalled(appURL)
        // On by default, tried once: after that the system's status is the
        // user's choice, including a removal in System Settings.
        if defaults.object(forKey: "rustkey.loginItemOffered") == nil {
            if loginItem.status() != .off {
                defaults.set(true, forKey: "rustkey.loginItemOffered")
            } else if loginItemInstalled {
                defaults.set(true, forKey: "rustkey.loginItemOffered")
                do {
                    try loginItem.register()
                } catch {
                    loginItemFailure = .add
                }
            }
        }
        launchAtLogin = loginItem.status()
        vietkey_set_mode(mode == .english ? 1 : 0)
        vietkey_set_tone_style(toneStyle == .old ? 0 : 1)
        vietkey_set_input_method(inputMethod == .vni ? 1 : 0)
        learned.applyToEngine()
    }

    static func statusTitle(for mode: InputMode) -> String {
        mode == .english ? "EN" : "VI"
    }

    static func statusAccessibilityLabel(for mode: InputMode) -> String {
        mode == .english
            ? NSLocalizedString("Rustkey: English", comment: "Menu-bar item, spoken")
            : NSLocalizedString("Rustkey: Vietnamese", comment: "Menu-bar item, spoken")
    }

    var statusTitle: String {
        Self.statusTitle(for: mode)
    }

    var statusAccessibilityLabel: String {
        Self.statusAccessibilityLabel(for: mode)
    }

    func frontmostChanged(bundleID: String?) {
        // Our own Settings window and menus never decide the typing mode.
        if let bundleID, bundleID == ownBundleID {
            return
        }
        self.bundleID = bundleID
        apply(modes.mode(for: bundleID))
    }

    func setMode(_ mode: InputMode) {
        modes.setMode(mode, for: bundleID)
        if bundleID == nil {
            defaultMode = mode
        }
        rememberedApps = Self.rememberedApps(modes)
        apply(mode)
    }

    func toggleMode() {
        setMode(mode == .english ? .vietnamese : .english)
    }

    func setMode(_ mode: InputMode, forApp bundleID: String) {
        modes.setMode(mode, for: bundleID)
        appModesChanged()
    }

    /// The app goes back to its default: English for terminals, IDEs and Adobe apps, else the default language.
    func forgetApp(_ bundleID: String) {
        modes.forget(bundleID)
        appModesChanged()
    }

    func forgetAllApps() {
        modes.forgetAll()
        appModesChanged()
    }

    private func appModesChanged() {
        rememberedApps = Self.rememberedApps(modes)
        let effective = modes.mode(for: bundleID)
        if effective != mode {
            apply(effective)
        }
    }

    private static func rememberedApps(_ modes: AppModes) -> [RememberedApp] {
        modes.remembered
            .map { RememberedApp(bundleID: $0.key, mode: $0.value) }
            .sorted { $0.bundleID < $1.bundleID }
    }

    func setDefaultMode(_ mode: InputMode) {
        modes.setDefaultMode(mode)
        defaultMode = mode
        let effective = modes.mode(for: bundleID)
        if effective != self.mode {
            apply(effective)
        }
    }

    func setInputMethod(_ method: InputMethod) {
        inputMethod = method
        defaults.set(method.rawValue, forKey: "rustkey.inputMethod")
        vietkey_set_input_method(method == .vni ? 1 : 0)
    }

    func setToneStyle(_ toneStyle: ToneStyle) {
        self.toneStyle = toneStyle
        defaults.set(toneStyle.rawValue, forKey: "rustkey.toneStyle")
        vietkey_set_tone_style(toneStyle == .old ? 0 : 1)
    }

    func setShortcuts(_ shortcuts: ShortcutSettings) {
        self.shortcuts = shortcuts
        defaults.set(shortcuts.optionZ, forKey: "rustkey.shortcut.optionZ")
        defaults.set(shortcuts.globe, forKey: "rustkey.shortcut.globe")
    }

    func setShowMark(_ showMark: Bool) {
        self.showMark = showMark
        defaults.set(showMark, forKey: "rustkey.showMark")
    }

    func setLaunchAtLogin(_ on: Bool) {
        if on && !loginItemInstalled {
            return
        }
        defaults.set(true, forKey: "rustkey.loginItemOffered")
        do {
            try on ? loginItem.register() : loginItem.unregister()
            loginItemFailure = nil
        } catch {
            loginItemFailure = on ? .add : .remove
        }
        launchAtLogin = loginItem.status()
    }

    /// Re-reads the system's status; a refusal note goes once the status moves.
    func refreshLoginItem() {
        let status = loginItem.status()
        if status != launchAtLogin {
            loginItemFailure = nil
        }
        launchAtLogin = status
    }

    var loginItemFailed: Bool {
        loginItemFailure != nil
    }

    func setInterfaceLanguage(_ language: InterfaceLanguage) {
        guard let languageDomain else {
            return
        }
        var domain = UserDefaults.standard.persistentDomain(forName: languageDomain) ?? [:]
        domain["AppleLanguages"] = language.appleLanguages
        UserDefaults.standard.setPersistentDomain(domain, forName: languageDomain)
        interfaceLanguage = language
    }

    /// True when the chosen language differs from the one this launch shows.
    func interfaceRestartNeeded(systemLanguages: [String] = AppState.systemLanguages()) -> Bool {
        interfaceLanguage.launchLanguage(systemLanguages: systemLanguages) != runningLanguage
    }

    static func systemLanguages() -> [String] {
        UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?["AppleLanguages"] as? [String] ?? []
    }

    func learn(_ word: String) {
        if learned.add(word) {
            learnedCount = learned.count
        }
    }

    func clearLearnedWords() {
        if learned.clear() {
            learnedCount = 0
        }
    }

    private func apply(_ mode: InputMode) {
        self.mode = mode
        vietkey_set_mode(mode == .english ? 1 : 0)
    }
}
