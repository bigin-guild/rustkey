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
    // Escape (keycode 53) with a replacement hands the keys to
    // `AppState.escapeRolledBack`, which learns them the second time.
    static func shouldLearn(keycode: UInt16, action: vietkey_action) -> Bool {
        keycode == 53 && action == VIETKEY_REPLACE
    }
}

/// The keys rolled back once with Escape, held in memory only: typed text the user hasn't chosen to keep.
struct RollbackMemory {
    private var once: [String] = []

    /// True when `keys` were rolled back before and `learn` kept them. One Escape can
    /// be a reflex, closing Spotlight or a dialog, so the first only gives the keys back.
    mutating func rolledBack(_ keys: String, learn: (String) -> Bool) -> Bool {
        guard let index = once.firstIndex(of: keys) else {
            once.append(keys)
            if once.count > 100 {
                once.removeFirst()
            }
            return false
        }
        guard learn(keys) else {
            return false
        }
        once.remove(at: index)
        return true
    }

    mutating func forget() {
        once.removeAll()
    }
}

final class LearnedWords {
    private(set) var words: Set<String>
    private let directory: URL?

    init(directory: URL?) {
        self.directory = directory
        words = directory.map(LearnedWords.load) ?? []
    }

    var sortedWords: [String] {
        words.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    static func defaultDirectory() -> URL {
        let base = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first ?? URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Rustkey", isDirectory: true)
    }

    /// Learns a word by its keys, so it stays as typed at word end; false when the word is
    /// not one word, has marks, or could not be persisted, so nothing changes. A word those
    /// keys type in any tone style or input method, if kept before, gives way: the latest choice wins.
    @discardableResult
    func add(_ word: String) -> Bool {
        let trimmed = LearnedWords.normalized(word)
        guard LearnedWords.isOneWord(trimmed), !LearnedWords.hasMarks(trimmed) else {
            return false
        }
        return insert(trimmed, replacing: words.filter { LearnedWords.hasMarks($0) && vietkey_keys_type(trimmed, $0) != 0 })
    }

    /// Keeps a word with marks as shown at word end; false when it is not one word, has no
    /// marks, or could not be persisted. Every learned key sequence that types it, in any tone
    /// style or input method, gives way.
    @discardableResult
    func keep(_ shown: String) -> Bool {
        let trimmed = LearnedWords.normalized(shown)
        guard LearnedWords.isOneWord(trimmed), LearnedWords.hasMarks(trimmed) else {
            return false
        }
        let keys = words.filter { !LearnedWords.hasMarks($0) && vietkey_keys_type($0, trimmed) != 0 }
        return insert(trimmed, replacing: keys)
    }

    private func insert(_ word: String, replacing others: Set<String>) -> Bool {
        let replaced = words.intersection(others)
        if words.contains(word) && replaced.isEmpty {
            return true
        }
        var updated = words
        updated.insert(word)
        updated.subtract(replaced)
        let replaces = !replaced.isEmpty
        guard save(updated) else {
            return false
        }
        words = updated
        if replaces {
            vietkey_clear_learned_words()
            applyToEngine()
        } else {
            vietkey_add_learned_word(word)
        }
        return true
    }

    /// The engine renders precomposed letters, so a pasted decomposed word is stored composed.
    static func normalized(_ word: String) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).precomposedStringWithCanonicalMapping
    }

    /// A learned word matches one word's keys, so a space inside could never match.
    static func isOneWord(_ word: String) -> Bool {
        let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty
            && !trimmed.unicodeScalars.contains { CharacterSet.whitespacesAndNewlines.contains($0) || $0.value < 0x20 }
    }

    /// Telex and VNI make these marks from plain keys, so a word carrying one is a rendering, never keys.
    static func hasMarks(_ word: String) -> Bool {
        let marks: Set<UInt32> = [0x300, 0x301, 0x302, 0x303, 0x306, 0x309, 0x31B, 0x323]
        return word.decomposedStringWithCanonicalMapping.unicodeScalars.contains {
            marks.contains($0.value) || $0 == "đ" || $0 == "Đ"
        }
    }

    /// False when the shorter list could not be persisted, so nothing changes.
    @discardableResult
    func remove(_ word: String) -> Bool {
        guard words.contains(word) else {
            return true
        }
        var updated = words
        updated.remove(word)
        guard save(updated) else {
            return false
        }
        words = updated
        vietkey_clear_learned_words()
        applyToEngine()
        return true
    }

    /// Replaces the list with `list`, saved once; false when a word is refused or the list
    /// could not be persisted, so nothing changes.
    @discardableResult
    func replace(with list: [String]) -> Bool {
        guard list.allSatisfy(LearnedWords.isOneWord) else {
            return false
        }
        let updated = Set(list.map(LearnedWords.normalized))
        guard save(updated) else {
            return false
        }
        words = updated
        vietkey_clear_learned_words()
        applyToEngine()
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

    /// Re-reads the file another process (the input method) saved to.
    func reload() {
        guard let directory else {
            return
        }
        words = LearnedWords.load(from: directory)
        vietkey_clear_learned_words()
        applyToEngine()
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
            let trimmed = LearnedWords.normalized(String(line))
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

struct Abbreviation: Equatable {
    let shortcut: String
    let expansion: String
}

enum AbbreviationProblem: Equatable {
    /// The file couldn't be written; the previous list stays.
    case notSaved
    /// The file on disk fails to parse at this line (0: not UTF-8 text); the built-ins are in use.
    case unreadableFile(line: Int)
    /// A save failed while the file read at launch is still unreadable at this line.
    case notSavedUnreadable(line: Int)
    case invalidImport(line: Int)
    case invalidEntry
    /// An expansion holds a line break, which the one-entry-per-line file can't keep.
    case lineBreak
}

/// The user's shortcut list, kept as `abbreviations.tsv` beside the learned words. Only the
/// engine parses: every text goes through it first, and Swift splits only what it returns.
final class AbbreviationStore {
    private(set) var entries: [Abbreviation] = []
    /// A problem with the file itself (unreadable at launch, or the last save failed), until a save succeeds.
    private(set) var lastingProblem: AbbreviationProblem?
    private let file: URL?
    // The line the file failed to parse at, at launch: it is kept as `.bak` before the first save.
    private var unreadableLine: Int?

    init(directory: URL?) {
        file = directory?.appendingPathComponent("abbreviations.tsv")
        let builtin = Self.parse(Data(Self.builtinText.utf8))
        if case let .success(text) = builtin {
            entries = Self.entries(fromParsed: text)
        }
        guard let file, FileManager.default.fileExists(atPath: file.path) else {
            apply(entries)
            return
        }
        switch Self.parse((try? Data(contentsOf: file)) ?? Data([0xFF])) {
        case let .success(text):
            entries = Self.entries(fromParsed: text)
        case let .failure(refusal):
            lastingProblem = .unreadableFile(line: refusal.line)
            unreadableLine = refusal.line
        }
        apply(entries)
    }

    static var builtinText: String {
        String(cString: vietkey_builtin_abbreviations())
    }

    struct Refusal: Error {
        /// The 1-based bad line, or 0 when the bytes aren't UTF-8 text.
        let line: Int
    }

    /// The engine's parse of `data`: LF-only `shortcut<TAB>expansion` lines, every one valid.
    static func parse(_ data: Data) -> Result<String, Refusal> {
        var line: Int32 = 0
        // Empty data has no base address, and a null pointer reads as "no text".
        var empty: UInt8 = 0
        let parsed = data.isEmpty
            ? vietkey_normalize_abbreviations(&empty, 0, &line)
            : data.withUnsafeBytes { buffer in
                vietkey_normalize_abbreviations(
                    buffer.bindMemory(to: UInt8.self).baseAddress, buffer.count, &line
                )
            }
        guard let parsed else {
            return .failure(Refusal(line: max(Int(line), 0)))
        }
        return .success(String(cString: parsed))
    }

    static func entries(fromParsed text: String) -> [Abbreviation] {
        text.split(separator: "\n").compactMap { line in
            guard let tab = line.firstIndex(of: "\t") else {
                return nil
            }
            return Abbreviation(shortcut: String(line[..<tab]), expansion: String(line[tab...].dropFirst()))
        }
    }

    static func text(_ list: [Abbreviation]) -> String {
        list.map { "\($0.shortcut)\t\($0.expansion)\n" }.joined()
    }

    /// Saves `list`, then applies it to the engine; a refused or unsaved list changes nothing.
    func replace(with list: [Abbreviation]) -> AbbreviationProblem? {
        // A list that reads back differently (a `#` shortcut, a pasted line break) is refused,
        // never saved with an entry silently dropped or split.
        guard case let .success(text) = Self.parse(Data(Self.text(list).utf8)),
              Self.entries(fromParsed: text) == list else {
            let split = list.contains { $0.expansion.unicodeScalars.contains { $0 == "\n" || $0 == "\r" } }
            return split ? .lineBreak : .invalidEntry
        }
        guard save(text) else {
            lastingProblem = notSavedProblem
            return lastingProblem
        }
        entries = list
        apply(entries)
        return nil
    }

    /// What a refused save reports: the file read at launch stays unreadable until a save succeeds.
    var notSavedProblem: AbbreviationProblem {
        unreadableLine.map { .notSavedUnreadable(line: $0) } ?? .notSaved
    }

    // `text` comes from the engine's own parse, so it holds no NUL to cut the C string short.
    // Every list here came from the engine's own parse, so only an engine not yet
    // initialised could refuse it, and the app initialises it before building AppState.
    private func apply(_ list: [Abbreviation]) {
        vietkey_set_abbreviations(Self.text(list))
    }

    /// `abbreviations.tsv.bak`, or `.bak-2`, `.bak-3`…: an older backup is the user's text too.
    private func freeBackupName(in directory: URL) -> URL {
        var candidate = directory.appendingPathComponent("abbreviations.tsv.bak")
        var number = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = directory.appendingPathComponent("abbreviations.tsv.bak-\(number)")
            number += 1
        }
        return candidate
    }

    private func save(_ text: String) -> Bool {
        guard let file else {
            return true
        }
        let directory = file.deletingLastPathComponent()
        do {
            try FileManager.default.createDirectory(
                at: directory,
                withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
            // Fails closed: a bad file that can't be copied is never overwritten. One the user
            // has since removed needs no copy.
            if unreadableLine != nil, FileManager.default.fileExists(atPath: file.path) {
                try FileManager.default.copyItem(at: file, to: freeBackupName(in: directory))
            }
            try Data(text.utf8).write(to: file, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
            unreadableLine = nil
            lastingProblem = nil
            return true
        } catch {
            return false
        }
    }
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
    /// The chosen shortcut is on (stored as `rustkey.shortcut.optionZ`, its name before it could be chosen).
    var custom: Bool
    var globe: Bool
    var shortcut: SwitchShortcut = .optionZ
}

/// The settings the engine types by, as Rustkey's defaults hold them; Rustkey and its
/// input method each apply them to their own engine.
struct EngineSettings {
    static let currentModeKey = "rustkey.currentMode"
    static let toneStyleKey = "rustkey.toneStyle"
    static let inputMethodKey = "rustkey.inputMethod"
    static let escapeRestoresKey = "rustkey.escapeRestores"
    static let quickTelexKey = "rustkey.quickTelex"
    static let quickConsonantsKey = "rustkey.quickConsonants"

    let toneStyle: ToneStyle
    let inputMethod: InputMethod
    let escapeRestores: Bool
    let quickTelex: Bool
    let quickConsonants: Bool

    init(defaults: UserDefaults) {
        toneStyle = ToneStyle(rawValue: defaults.string(forKey: Self.toneStyleKey) ?? "") ?? .old
        inputMethod = InputMethod(rawValue: defaults.string(forKey: Self.inputMethodKey) ?? "") ?? .telex
        escapeRestores = defaults.object(forKey: Self.escapeRestoresKey) as? Bool ?? true
        quickTelex = defaults.bool(forKey: Self.quickTelexKey)
        quickConsonants = defaults.bool(forKey: Self.quickConsonantsKey)
    }

    func apply() {
        Self.apply(toneStyle: toneStyle)
        Self.apply(inputMethod: inputMethod)
        Self.apply(escapeRestores: escapeRestores)
        Self.apply(quickTelex: quickTelex)
        Self.apply(quickConsonants: quickConsonants)
    }

    static func apply(mode: InputMode) {
        vietkey_set_mode(mode == .english ? 1 : 0)
    }

    static func apply(toneStyle: ToneStyle) {
        vietkey_set_tone_style(toneStyle == .old ? 0 : 1)
    }

    static func apply(inputMethod: InputMethod) {
        vietkey_set_input_method(inputMethod == .vni ? 1 : 0)
    }

    static func apply(escapeRestores: Bool) {
        vietkey_set_escape_restores(escapeRestores ? 1 : 0)
    }

    static func apply(quickTelex: Bool) {
        vietkey_set_quick_telex(quickTelex ? 1 : 0)
    }

    static func apply(quickConsonants: Bool) {
        vietkey_set_quick_consonants(quickConsonants ? 1 : 0)
    }
}

final class AppState: ObservableObject {
    @Published private(set) var mode: InputMode
    @Published private(set) var defaultMode: InputMode
    @Published private(set) var toneStyle: ToneStyle
    @Published private(set) var inputMethod: InputMethod = .telex
    @Published private(set) var learnedWords: [String]
    @Published private(set) var shortcuts: ShortcutSettings
    /// While Settings records a shortcut, no shortcut switches the language.
    @Published private(set) var recordingShortcut = false
    /// The character the current layout prints on a keycode, for shortcut names.
    var keyName: (UInt16) -> String? = SwitchShortcut.usKey
    @Published private(set) var showMark: Bool
    @Published private(set) var quickTelex: Bool
    @Published private(set) var quickConsonants: Bool
    /// Whether Escape right after a converted word gives back the typed keys.
    @Published private(set) var escapeRestores: Bool
    /// Apps with a language chosen for them, by bundle ID.
    @Published private(set) var rememberedApps: [RememberedApp] = []
    @Published private(set) var launchAtLogin: LoginItemStatus = .off
    /// The request macOS refused last, until it succeeds or the status moves.
    @Published private(set) var loginItemFailure: LoginItemRequest?
    /// Whether the Rustkey input source is in the input menu; assumed until Settings reads it.
    @Published private(set) var inputSourceAdded = true
    private let readInputSourceAdded: () -> Bool
    @Published private(set) var interfaceLanguage: InterfaceLanguage
    @Published private(set) var abbreviations: [Abbreviation] = []
    /// The last thing that went wrong with the list, until an edit succeeds.
    @Published private(set) var abbreviationProblem: AbbreviationProblem?
    private var abbreviationStore: AbbreviationStore!
    let loginItemInstalled: Bool
    private let languageDomain: String?
    private let runningLanguage: String
    private(set) var bundleID: String?
    private let defaults: UserDefaults
    private let modes: AppModes
    private let learned: LearnedWords
    private let ownBundleID: String?
    private var rollbacks = RollbackMemory()
    private let loginItem: LoginItem
    /// Called after every change the input method reads (settings, mode, learned words, abbreviations).
    var settingsChanged: () -> Void = {}

    init(
        defaults: UserDefaults = .standard,
        ownBundleID: String? = Bundle.main.bundleIdentifier,
        learnedDirectory: URL? = nil,
        loginItem: LoginItem = .none,
        appURL: URL = Bundle.main.bundleURL,
        languageDomain: String? = Bundle.main.bundleIdentifier,
        runningLanguage: String = Bundle.main.preferredLocalizations.first ?? "en",
        abbreviationsDirectory: URL? = nil,
        inputSourceAdded: @escaping () -> Bool = { true }
    ) {
        self.defaults = defaults
        readInputSourceAdded = inputSourceAdded
        // Every version writes `rustkey.` settings once it has run, so none means a new install.
        let newInstall = !defaults.dictionaryRepresentation().keys.contains { $0.hasPrefix("rustkey.") }
        self.languageDomain = languageDomain
        self.runningLanguage = runningLanguage
        interfaceLanguage = InterfaceLanguage(
            appleLanguages: languageDomain.flatMap { UserDefaults.standard.persistentDomain(forName: $0)?["AppleLanguages"] }
        )
        self.ownBundleID = ownBundleID
        modes = AppModes(defaults: defaults)
        learned = LearnedWords(directory: learnedDirectory)
        learnedWords = learned.sortedWords
        defaultMode = modes.defaultMode
        bundleID = nil
        mode = modes.mode(for: nil)
        let engine = EngineSettings(defaults: defaults)
        toneStyle = engine.toneStyle
        inputMethod = engine.inputMethod
        let shortcut = (defaults.object(forKey: "rustkey.shortcut.keycode") as? Int).flatMap { keycode in
            (defaults.object(forKey: "rustkey.shortcut.modifiers") as? Int).flatMap {
                SwitchShortcut(storedKeycode: keycode, storedModifiers: $0)
            }
        } ?? (newInstall ? .controlShift : .optionZ)
        if defaults.object(forKey: "rustkey.shortcut.keycode") == nil {
            // Saved, so a later change of default never moves anyone's shortcut.
            defaults.set(shortcut.storedKeycode, forKey: "rustkey.shortcut.keycode")
            defaults.set(shortcut.storedModifiers, forKey: "rustkey.shortcut.modifiers")
        }
        shortcuts = ShortcutSettings(
            custom: defaults.object(forKey: "rustkey.shortcut.optionZ") as? Bool ?? true,
            globe: defaults.object(forKey: "rustkey.shortcut.globe") as? Bool ?? true,
            shortcut: shortcut
        )
        showMark = defaults.object(forKey: "rustkey.showMark") as? Bool ?? true
        quickTelex = engine.quickTelex
        quickConsonants = engine.quickConsonants
        escapeRestores = engine.escapeRestores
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
        EngineSettings.apply(mode: mode)
        defaults.set(mode.rawValue, forKey: EngineSettings.currentModeKey)
        engine.apply()
        learned.applyToEngine()
        abbreviationStore = AbbreviationStore(directory: abbreviationsDirectory)
        abbreviations = abbreviationStore.entries
        abbreviationProblem = abbreviationStore.lastingProblem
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

    /// The remembered apps become `apps` exactly.
    func replaceRememberedApps(_ apps: [String: InputMode]) {
        modes.forgetAll()
        for (bundleID, mode) in apps {
            modes.setMode(mode, for: bundleID)
        }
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
        defaults.set(method.rawValue, forKey: EngineSettings.inputMethodKey)
        EngineSettings.apply(inputMethod: method)
        settingsChanged()
    }

    func setToneStyle(_ toneStyle: ToneStyle) {
        self.toneStyle = toneStyle
        defaults.set(toneStyle.rawValue, forKey: EngineSettings.toneStyleKey)
        EngineSettings.apply(toneStyle: toneStyle)
        settingsChanged()
    }


    /// The Quick settings change Telex keys only, so VNI greys out their switches.
    var telexOptionsAvailable: Bool {
        inputMethod == .telex
    }

    func setQuickTelex(_ on: Bool) {
        quickTelex = on
        defaults.set(on, forKey: EngineSettings.quickTelexKey)
        EngineSettings.apply(quickTelex: on)
        settingsChanged()
    }

    func setEscapeRestores(_ on: Bool) {
        if !on {
            rollbacks.forget()
        }
        escapeRestores = on
        defaults.set(on, forKey: EngineSettings.escapeRestoresKey)
        EngineSettings.apply(escapeRestores: on)
        settingsChanged()
    }

    func setQuickConsonants(_ on: Bool) {
        quickConsonants = on
        defaults.set(on, forKey: EngineSettings.quickConsonantsKey)
        EngineSettings.apply(quickConsonants: on)
        settingsChanged()
    }

    func setShortcuts(_ shortcuts: ShortcutSettings) {
        self.shortcuts = shortcuts
        defaults.set(shortcuts.custom, forKey: "rustkey.shortcut.optionZ")
        defaults.set(shortcuts.globe, forKey: "rustkey.shortcut.globe")
        defaults.set(shortcuts.shortcut.storedKeycode, forKey: "rustkey.shortcut.keycode")
        defaults.set(shortcuts.shortcut.storedModifiers, forKey: "rustkey.shortcut.modifiers")
    }

    func setRecordingShortcut(_ recording: Bool) {
        recordingShortcut = recording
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

    /// Settings re-reads it when its window is built and whenever it becomes key: the user adds the source in System Settings.
    func refreshInputSource() {
        let added = readInputSourceAdded()
        if added != inputSourceAdded {
            inputSourceAdded = added
        }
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

    /// Adds a shortcut, or replaces the expansion of one already listed. False when refused or not saved.
    @discardableResult
    func addAbbreviation(shortcut: String, expansion: String) -> Bool {
        let entry = Abbreviation(shortcut: shortcut, expansion: expansion)
        var list = abbreviations
        if let index = list.firstIndex(where: { $0.shortcut == shortcut }) {
            list[index] = entry
        } else {
            list.append(entry)
        }
        return replaceAbbreviations(list)
    }

    /// False when the list could not be saved, so it stays as it was.
    @discardableResult
    func removeAbbreviation(_ shortcut: String) -> Bool {
        replaceAbbreviations(abbreviations.filter { $0.shortcut != shortcut })
    }

    /// False when the list could not be saved, so it stays as it was. A built-in list that
    /// fails to parse is reported as a failed save: nothing changed, the previous list stays.
    @discardableResult
    func restoreDefaultAbbreviations(from builtin: String = AbbreviationStore.builtinText) -> Bool {
        guard case let .success(text) = AbbreviationStore.parse(Data(builtin.utf8)) else {
            abbreviationProblem = abbreviationStore.notSavedProblem
            return false
        }
        return replaceAbbreviations(AbbreviationStore.entries(fromParsed: text))
    }

    /// Merges `text`: its shortcuts replace the same ones in the list, the rest are added.
    @discardableResult
    func importAbbreviations(_ text: String) -> Bool {
        importAbbreviations(data: Data(text.utf8))
    }

    private func importAbbreviations(data: Data) -> Bool {
        let parsed: String
        switch AbbreviationStore.parse(data) {
        case let .success(text):
            parsed = text
        case let .failure(refusal):
            abbreviationProblem = .invalidImport(line: refusal.line)
            return false
        }
        var list = abbreviations
        for entry in AbbreviationStore.entries(fromParsed: parsed) {
            if let index = list.firstIndex(where: { $0.shortcut == entry.shortcut }) {
                list[index] = entry
            } else {
                list.append(entry)
            }
        }
        return replaceAbbreviations(list)
    }

    /// Imports a file; one that can't be read as UTF-8 text is refused as line 0.
    @discardableResult
    func importAbbreviations(contentsOf url: URL) -> Bool {
        guard let data = try? Data(contentsOf: url) else {
            abbreviationProblem = .invalidImport(line: 0)
            return false
        }
        return importAbbreviations(data: data)
    }

    /// The sheet's notices (a refused entry or import) go when it closes, and the file's own problem, if any, shows again.
    func clearAbbreviationNotice() {
        abbreviationProblem = abbreviationStore.lastingProblem
    }

    func exportAbbreviations() -> String {
        AbbreviationStore.text(abbreviations)
    }

    /// False when the list is refused or not saved, so it stays as it was.
    @discardableResult
    func replaceAbbreviations(_ list: [Abbreviation]) -> Bool {
        let problem = abbreviationStore.replace(with: list)
        abbreviationProblem = problem ?? abbreviationStore.lastingProblem
        if problem == nil {
            abbreviations = abbreviationStore.entries
            settingsChanged()
        }
        return problem == nil
    }

    var learnedCount: Int {
        learnedWords.count
    }

    /// False when the word was refused or could not be saved.
    @discardableResult
    func learn(_ word: String) -> Bool {
        let added = learned.add(word)
        learnedWords = learned.sortedWords
        settingsChanged()
        return added
    }

    /// The word `keys` show with the current settings, when it carries marks; the text
    /// itself when it already has marks; nil when it is not one word or shows no marks.
    func shownForm(of keys: String) -> String? {
        let trimmed = LearnedWords.normalized(keys)
        guard LearnedWords.isOneWord(trimmed) else {
            return nil
        }
        // Rustkey types Vietnamese in its own Settings field too, so the field often
        // already shows the word.
        if LearnedWords.hasMarks(trimmed) {
            return trimmed
        }
        guard let rendered = vietkey_render_keys(trimmed) else {
            return nil
        }
        let shown = String(cString: rendered)
        return LearnedWords.hasMarks(shown) ? shown : nil
    }

    /// Whether Return keeps `text` as shown rather than adding it as keys: it has marks, or
    /// it is the keys of `lastShown`, the marked word the field showed before Rustkey's own
    /// word end on Return turned it back into keys.
    func returnKeeps(_ text: String, lastShown: String?) -> Bool {
        let trimmed = LearnedWords.normalized(text)
        if LearnedWords.hasMarks(trimmed) {
            return true
        }
        guard let lastShown else {
            return false
        }
        return shownForm(of: trimmed) == LearnedWords.normalized(lastShown)
    }

    /// Keeps the word `text` shows (the text itself when it has marks), so it stays as
    /// shown; false when there is none or it could not be saved.
    @discardableResult
    func keepShown(_ text: String) -> Bool {
        guard let shown = shownForm(of: text) else {
            return false
        }
        let kept = learned.keep(shown)
        learnedWords = learned.sortedWords
        settingsChanged()
        return kept
    }

    /// True when `keys` were rolled back before and are now learned.
    @discardableResult
    func escapeRolledBack(_ keys: String) -> Bool {
        rollbacks.rolledBack(keys) { learn($0) }
    }

    /// False when the shorter list could not be saved.
    @discardableResult
    func removeLearnedWord(_ word: String) -> Bool {
        let removed = learned.remove(word)
        learnedWords = learned.sortedWords
        settingsChanged()
        return removed
    }

    /// False when a word is refused or the list could not be saved, so it stays as it was.
    @discardableResult
    func replaceLearnedWords(_ list: [String]) -> Bool {
        let replaced = learned.replace(with: list)
        learnedWords = learned.sortedWords
        settingsChanged()
        return replaced
    }

    func clearLearnedWords() {
        rollbacks.forget()
        learned.clear()
        learnedWords = learned.sortedWords
        settingsChanged()
    }

    private func apply(_ mode: InputMode) {
        let changed = mode != self.mode
        self.mode = mode
        EngineSettings.apply(mode: mode)
        // Called on every app switch; the input method only needs to hear of a change.
        if changed {
            defaults.set(mode.rawValue, forKey: EngineSettings.currentModeKey)
            settingsChanged()
        }
    }

    /// The input method learned a word into the shared file.
    func reloadLearnedWords() {
        learned.reload()
        learnedWords = learned.sortedWords
    }
}
