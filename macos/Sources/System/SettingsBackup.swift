import Foundation

/// Every setting, abbreviation, learned word and remembered app, as one JSON file. A key the
/// file leaves out keeps its setting on restore, and a key Rustkey doesn't know is ignored.
struct SettingsBackup: Codable, Equatable {
    static let formatName = "Rustkey settings"
    static let currentVersion = 1
    /// A backup is a few kilobytes; a larger file is a wrong pick, refused before it is read.
    static let maxSize = 10 * 1024 * 1024

    struct Shortcut: Codable, Equatable {
        var enabled: Bool
        var keycode: Int
        var modifiers: Int
    }

    struct Entry: Codable, Equatable {
        var shortcut: String
        var expansion: String
    }

    var format = SettingsBackup.formatName
    var version = SettingsBackup.currentVersion
    var defaultLanguage: String?
    var apps: [String: String]?
    var inputMethod: String?
    var toneStyle: String?
    var capitalizeSentences: Bool?
    var quickTelex: Bool?
    var quickConsonants: Bool?
    var escapeRestores: Bool?
    var switchShortcut: Shortcut?
    var globeKey: Bool?
    var showBadge: Bool?
    var interfaceLanguage: String?
    var abbreviations: [Entry]?
    var learnedWords: [String]?

    func encoded() -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return (try? encoder.encode(self)) ?? Data()
    }

    /// The file's bytes, or why it can't be one.
    static func data(at url: URL) -> Result<Data, SettingsBackupProblem> {
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize else {
            return .failure(.unreadable)
        }
        guard size <= maxSize else {
            return .failure(.notABackup)
        }
        guard let data = try? Data(contentsOf: url) else {
            return .failure(.unreadable)
        }
        return .success(data)
    }

    /// The settings a backup holds, each one checked, or why the file is refused.
    static func read(_ data: Data) -> Result<Checked, SettingsBackupProblem> {
        // The header first: a newer file may change what a key holds, and it should say so.
        struct Header: Decodable {
            var format: String?
            var version: Int?
        }
        guard let header = try? JSONDecoder().decode(Header.self, from: data),
              header.format == formatName,
              let version = header.version,
              version >= 1 else {
            return .failure(.notABackup)
        }
        guard version <= currentVersion else {
            return .failure(.newerVersion)
        }
        guard let backup = try? JSONDecoder().decode(SettingsBackup.self, from: data),
              let checked = backup.checked() else {
            return .failure(.notABackup)
        }
        return .success(checked)
    }

    struct Checked {
        var defaultMode: InputMode?
        var apps: [String: InputMode]?
        var inputMethod: InputMethod?
        var toneStyle: ToneStyle?
        var capitalizeSentences: Bool?
        var quickTelex: Bool?
        var quickConsonants: Bool?
        var escapeRestores: Bool?
        var shortcut: (enabled: Bool, shortcut: SwitchShortcut)?
        var globe: Bool?
        var showBadge: Bool?
        var interfaceLanguage: InterfaceLanguage?
        var abbreviations: [Abbreviation]?
        var learnedWords: [String]?
    }

    /// nil when any value is one Settings would refuse.
    private func checked() -> Checked? {
        var result = Checked()
        if let defaultLanguage {
            guard let mode = InputMode(rawValue: defaultLanguage) else { return nil }
            result.defaultMode = mode
        }
        if let apps {
            var modes: [String: InputMode] = [:]
            for (bundleID, code) in apps {
                guard !bundleID.isEmpty, let mode = InputMode(rawValue: code) else { return nil }
                modes[bundleID] = mode
            }
            result.apps = modes
        }
        if let inputMethod {
            guard let method = InputMethod(rawValue: inputMethod) else { return nil }
            result.inputMethod = method
        }
        if let toneStyle {
            guard let style = ToneStyle(rawValue: toneStyle) else { return nil }
            result.toneStyle = style
        }
        if let switchShortcut {
            guard let shortcut = SwitchShortcut(storedKeycode: switchShortcut.keycode, storedModifiers: switchShortcut.modifiers) else {
                return nil
            }
            result.shortcut = (switchShortcut.enabled, shortcut)
        }
        if let interfaceLanguage {
            guard let language = InterfaceLanguage(backupCode: interfaceLanguage) else { return nil }
            result.interfaceLanguage = language
        }
        if let abbreviations {
            let list = abbreviations.map { Abbreviation(shortcut: $0.shortcut, expansion: $0.expansion) }
            // The same check a save makes, so a restore is never refused halfway through.
            guard case let .success(text) = AbbreviationStore.parse(Data(AbbreviationStore.text(list).utf8)),
                  AbbreviationStore.entries(fromParsed: text) == list else {
                return nil
            }
            result.abbreviations = list
        }
        if let learnedWords {
            guard learnedWords.allSatisfy(LearnedWords.isOneWord) else { return nil }
            result.learnedWords = learnedWords
        }
        result.capitalizeSentences = capitalizeSentences
        result.quickTelex = quickTelex
        result.quickConsonants = quickConsonants
        result.escapeRestores = escapeRestores
        result.globe = globeKey
        result.showBadge = showBadge
        return result
    }
}

enum SettingsBackupProblem: Error, Equatable {
    case notABackup
    case unreadable
    case newerVersion
    /// The abbreviations or learned words file could not be written.
    case notSaved
    /// Back Up… could not write the file the user chose.
    case saveFailed

    var title: String {
        switch self {
        case .notABackup:
            return NSLocalizedString("This file isn't a Rustkey backup", comment: "Alert title")
        case .unreadable:
            return NSLocalizedString("Rustkey couldn't read this file", comment: "Alert title")
        case .newerVersion:
            return NSLocalizedString("This backup is from a newer Rustkey", comment: "Alert title")
        case .notSaved:
            return NSLocalizedString("Some of the backup wasn't restored", comment: "Alert title")
        case .saveFailed:
            return NSLocalizedString("Rustkey couldn't save the backup", comment: "Alert title")
        }
    }

    var message: String {
        switch self {
        case .notABackup, .unreadable:
            return NSLocalizedString("Nothing was changed.", comment: "Alert message")
        case .newerVersion:
            return NSLocalizedString("Update Rustkey, then restore it. Nothing was changed.", comment: "Alert message")
        case .notSaved:
            return NSLocalizedString("Rustkey couldn't save the abbreviations or learned words. Try again.", comment: "Alert message")
        case .saveFailed:
            return NSLocalizedString("Choose another folder and try again.", comment: "Alert message")
        }
    }
}

enum SettingsBackupCopy {
    static let section = NSLocalizedString("Backup", comment: "Settings section")
    static let row = NSLocalizedString("Settings file", comment: "Settings row")
    static let backUp = NSLocalizedString("Back Up…", comment: "Button")
    static let restore = NSLocalizedString("Restore…", comment: "Button")
    static let footer = NSLocalizedString("Holds your settings, abbreviations, learned words and remembered apps.", comment: "")
    static let confirmTitle = NSLocalizedString("Restore settings from this backup?", comment: "")
    static let confirmMessage = NSLocalizedString("Your current settings, abbreviations, learned words and remembered apps are replaced.", comment: "")
    static let confirmButton = NSLocalizedString("Restore", comment: "Confirm button")
    static let fileName = "Rustkey Settings.json"
}

extension InterfaceLanguage {
    var backupCode: String {
        switch self {
        case .system: return "system"
        case .vietnamese: return "vi"
        case .english: return "en"
        }
    }

    init?(backupCode: String) {
        guard let language = InterfaceLanguage.allCases.first(where: { $0.backupCode == backupCode }) else {
            return nil
        }
        self = language
    }
}

extension AppState {
    func backup() -> SettingsBackup {
        SettingsBackup(
            defaultLanguage: defaultMode.rawValue,
            apps: Dictionary(uniqueKeysWithValues: rememberedApps.map { ($0.bundleID, $0.mode.rawValue) }),
            inputMethod: inputMethod.rawValue,
            toneStyle: toneStyle.rawValue,
            capitalizeSentences: capitalizeSentences,
            quickTelex: quickTelex,
            quickConsonants: quickConsonants,
            escapeRestores: escapeRestores,
            switchShortcut: .init(
                enabled: shortcuts.custom,
                keycode: shortcuts.shortcut.storedKeycode,
                modifiers: shortcuts.shortcut.storedModifiers
            ),
            globeKey: shortcuts.globe,
            showBadge: showMark,
            interfaceLanguage: interfaceLanguage.backupCode,
            abbreviations: abbreviations.map { .init(shortcut: $0.shortcut, expansion: $0.expansion) },
            learnedWords: learnedWords
        )
    }

    /// Readable by the user only, from its first byte: the backup holds the learned words and
    /// may be saved in a shared folder. Written beside the target, then renamed over it.
    func saveBackup(to url: URL) throws {
        let temporary = url.deletingLastPathComponent()
            .appendingPathComponent(".\(url.lastPathComponent).\(UUID().uuidString)")
        let descriptor = open(temporary.path, O_WRONLY | O_CREAT | O_EXCL, 0o600)
        guard descriptor >= 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        do {
            try handle.write(contentsOf: backup().encoded())
            // On disk before the rename, so a power loss can't leave an empty backup in its place.
            try handle.synchronize()
            try handle.close()
            guard rename(temporary.path, url.path) == 0 else {
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
        } catch {
            unlink(temporary.path)
            throw error
        }
    }

    /// nil when restored. The file is checked whole first, so a refusal changes nothing.
    func restore(_ data: Data) -> SettingsBackupProblem? {
        let checked: SettingsBackup.Checked
        switch SettingsBackup.read(data) {
        case let .success(value):
            checked = value
        case let .failure(problem):
            return problem
        }
        // Preferences first: they can't fail, unlike the two files after them.
        if let mode = checked.defaultMode {
            setDefaultMode(mode)
        }
        if let apps = checked.apps {
            replaceRememberedApps(apps)
        }
        if let method = checked.inputMethod {
            setInputMethod(method)
        }
        if let style = checked.toneStyle {
            setToneStyle(style)
        }
        if let on = checked.capitalizeSentences {
            setCapitalizeSentences(on)
        }
        if let on = checked.quickTelex {
            setQuickTelex(on)
        }
        if let on = checked.quickConsonants {
            setQuickConsonants(on)
        }
        if let on = checked.escapeRestores {
            setEscapeRestores(on)
        }
        if checked.shortcut != nil || checked.globe != nil {
            setShortcuts(ShortcutSettings(
                custom: checked.shortcut?.enabled ?? shortcuts.custom,
                globe: checked.globe ?? shortcuts.globe,
                shortcut: checked.shortcut?.shortcut ?? shortcuts.shortcut
            ))
        }
        if let on = checked.showBadge {
            setShowMark(on)
        }
        if let language = checked.interfaceLanguage {
            setInterfaceLanguage(language)
        }
        var saved = true
        if let list = checked.abbreviations {
            saved = replaceAbbreviations(list) && saved
        }
        if let words = checked.learnedWords {
            saved = replaceLearnedWords(words) && saved
        }
        return saved ? nil : .notSaved
    }
}
