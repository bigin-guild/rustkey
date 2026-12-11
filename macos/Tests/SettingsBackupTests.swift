import Foundation

@main
struct SettingsBackupTests {
    static var failures = 0
    static var domains: [String] = []
    static var directories: [URL] = []

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func main() {
        backupHoldsEverySetting()
        restoreReplacesEverything()
        missingAndUnknownKeys()
        anOlderBackupWithCapitalsRestores()
        invalidFilesChangeNothing()
        savedFileIsPrivate()
        filesAreReadSafely()
        for name in domains {
            UserDefaults.standard.removePersistentDomain(forName: name)
        }
        for directory in directories {
            try? FileManager.default.removeItem(at: directory)
        }
        if failures > 0 {
            exit(1)
        }
        print("settings backup tests: all cases pass")
    }

    struct Fixture {
        let state: AppState
        let defaults: UserDefaults
        let name: String
        let directory: URL

        func relaunch() -> AppState {
            vietkey_init(0)
            return AppState(
                defaults: defaults,
                ownBundleID: "dev.rustkey.app",
                learnedDirectory: directory,
                languageDomain: name,
                abbreviationsDirectory: directory
            )
        }
    }

    static func fixture() -> Fixture {
        let name = "dev.rustkey.settings-backup-tests.\(UUID().uuidString)"
        domains.append(name)
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("rustkey-backup-\(UUID().uuidString)", isDirectory: true)
        directories.append(directory)
        vietkey_init(0)
        let state = AppState(
            defaults: defaults,
            ownBundleID: "dev.rustkey.app",
            learnedDirectory: directory,
            languageDomain: name,
            abbreviationsDirectory: directory
        )
        return Fixture(state: state, defaults: defaults, name: name, directory: directory)
    }

    static let shortcut = SwitchShortcut(keycode: 6, modifiers: [.control, .shift])

    // Every setting away from its default, so a restore can't pass by accident.
    static func customize(_ state: AppState) {
        state.setDefaultMode(.english)
        state.setMode(.english, forApp: "com.apple.TextEdit")
        state.setMode(.vietnamese, forApp: "com.apple.Terminal")
        state.setInputMethod(.vni)
        state.setToneStyle(.new)
        state.setQuickTelex(true)
        state.setQuickConsonants(true)
        state.setEscapeRestores(false)
        state.setShortcuts(ShortcutSettings(custom: false, globe: false, shortcut: shortcut))
        state.setShowMark(false)
        state.setInterfaceLanguage(.vietnamese)
        state.addAbbreviation(shortcut: "kq", expansion: "kết quả")
        state.removeAbbreviation("vn")
        state.learn("mass")
        state.learn("toolbarr")
    }

    static func json(_ data: Data) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }

    static func backupHoldsEverySetting() {
        let fixture = fixture()
        customize(fixture.state)
        let file = json(fixture.state.backup().encoded())
        expect(file["format"] as? String == "Rustkey settings", "format: \(String(describing: file["format"]))")
        expect(file["version"] as? Int == 1, "version: \(String(describing: file["version"]))")
        expect(file["defaultLanguage"] as? String == "en", "default language")
        expect(file["apps"] as? [String: String] == ["com.apple.TextEdit": "en", "com.apple.Terminal": "vi"], "apps: \(String(describing: file["apps"]))")
        expect(file["inputMethod"] as? String == "vni", "input method")
        expect(file["toneStyle"] as? String == "new", "tone style")
        // AC-002: the setting is gone, so a backup doesn't name it.
        expect(file["capitalizeSentences"] == nil, "the backup still holds Capitalize sentences")
        expect(file["quickTelex"] as? Bool == true, "quick telex")
        expect(file["quickConsonants"] as? Bool == true, "quick consonants")
        expect(file["escapeRestores"] as? Bool == false, "escape restores")
        let switchShortcut = file["switchShortcut"] as? [String: Any] ?? [:]
        expect(switchShortcut["enabled"] as? Bool == false, "switch shortcut enabled")
        expect(switchShortcut["keycode"] as? Int == 6, "switch shortcut keycode")
        expect(switchShortcut["modifiers"] as? Int == shortcut.storedModifiers, "switch shortcut modifiers")
        expect(file["globeKey"] as? Bool == false, "globe key")
        expect(file["showBadge"] as? Bool == false, "badge")
        expect(file["interfaceLanguage"] as? String == "vi", "interface language")
        let abbreviations = file["abbreviations"] as? [[String: String]] ?? []
        expect(abbreviations.contains(["shortcut": "kq", "expansion": "kết quả"]), "an added abbreviation is missing")
        expect(!abbreviations.contains { $0["shortcut"] == "vn" }, "a removed abbreviation is present")
        expect(abbreviations.count == fixture.state.abbreviations.count, "abbreviation count")
        expect(Set(file["learnedWords"] as? [String] ?? []) == ["mass", "toolbarr"], "learned words")
        expect(file["openAtLogin"] == nil && file["launchAtLogin"] == nil, "open at login is in the backup")
    }

    // `a` then the 1 key: á in VNI only. The backup's default language is English, so
    // the check types in Vietnamese, as the language shortcut would.
    static func typesVNI() -> Bool {
        vietkey_set_mode(0)
        vietkey_reset()
        _ = vietkey_process_key(0, 0, 0)
        let result = vietkey_process_key(18, 0, 0)
        vietkey_reset()
        return result.action == VIETKEY_REPLACE
    }

    static func restoreReplacesEverything() {
        let source = fixture()
        customize(source.state)
        let backup = source.state.backup().encoded()

        let target = fixture()
        target.state.setMode(.english, forApp: "com.example.Other")
        target.state.learn("vieetj")
        expect(target.state.restore(backup) == nil, "a valid backup was refused")
        check(target.state, "after restore")
        expect(typesVNI(), "the restored VNI did not reach the engine")
        checkEngine("after restore")

        let relaunched = target.relaunch()
        check(relaunched, "after relaunch")
        expect(typesVNI(), "the restored VNI was not applied at launch")
        checkEngine("after relaunch")
        expect(relaunched.backup().encoded() == backup, "a backup of the restored settings differs")
    }

    static let keycodes: [Character: UInt16] = [
        "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12,
        "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "o": 31, "u": 32, "i": 34, "p": 35, "l": 37, "j": 38,
        "k": 40, "n": 45, "m": 46, " ": 49, ".": 47,
    ]

    // The screen after typing `keys` in Vietnamese mode, lowercased.
    static func typed(_ keys: String) -> String {
        screen(keys).lowercased()
    }

    static func screen(_ keys: String) -> String {
        vietkey_set_mode(0)
        vietkey_reset()
        var screen: [Character] = []
        for ch in keys {
            let result = vietkey_process_char(keycodes[ch] ?? 0, ch.unicodeScalars.first!.value, 0, 0)
            if result.action == VIETKEY_PASS_THROUGH {
                screen.append(ch)
                continue
            }
            screen.removeLast(min(Int(result.backspaces), screen.count))
            screen += Array(result.text.map { String(cString: $0) } ?? "")
            if result.action == VIETKEY_REPLACE_AND_PASS {
                screen.append(ch)
            }
        }
        vietkey_reset()
        return String(screen)
    }

    // The restored lists and tone style, probed in Telex: the learned words and
    // abbreviations live in the engine whatever the input method.
    static func checkEngine(_ when: String) {
        vietkey_set_input_method(0)
        defer { vietkey_set_input_method(1) }
        expect(typed("kq ") == "kết quả ", "\(when): kq gives \(typed("kq "))")
        expect(typed("vn ") == "vn ", "\(when): the removed vn gives \(typed("vn "))")
        expect(typed("toolbarr ") == "toolbarr ", "\(when): the learned toolbarr gives \(typed("toolbarr "))")
        expect(typed("vieetj ") == "việt ", "\(when): the replaced vieetj gives \(typed("vieetj "))")
        expect(typed("hoaf ") == "hoà ", "\(when): the new tone style gives \(typed("hoaf "))")
        expect(typed("ccos ") == "chó ", "\(when): Quick Telex gives \(typed("ccos "))")
        expect(typed("fas ") == "phá ", "\(when): Quick consonants give \(typed("fas "))")
    }

    static func check(_ state: AppState, _ when: String) {
        expect(state.defaultMode == .english, "\(when): default language")
        expect(Set(state.rememberedApps.map(\.bundleID)) == ["com.apple.TextEdit", "com.apple.Terminal"], "\(when): apps \(state.rememberedApps.map(\.bundleID))")
        expect(state.inputMethod == .vni, "\(when): input method")
        expect(state.toneStyle == .new, "\(when): tone style")
        expect(state.quickTelex && state.quickConsonants, "\(when): toggles")
        expect(!state.escapeRestores, "\(when): escape restores")
        expect(state.shortcuts == ShortcutSettings(custom: false, globe: false, shortcut: shortcut), "\(when): shortcuts")
        expect(!state.showMark, "\(when): badge")
        expect(state.interfaceLanguage == .vietnamese, "\(when): interface language")
        expect(state.abbreviations.contains(Abbreviation(shortcut: "kq", expansion: "kết quả")), "\(when): added abbreviation")
        expect(!state.abbreviations.contains { $0.shortcut == "vn" }, "\(when): removed abbreviation")
        expect(Set(state.learnedWords) == ["mass", "toolbarr"], "\(when): learned words \(state.learnedWords)")
    }

    static func missingAndUnknownKeys() {
        let fixture = fixture()
        fixture.state.setToneStyle(.new)
        fixture.state.learn("mass")
        let partial = Data(#"{"format": "Rustkey settings", "version": 1, "inputMethod": "vni", "colour": "teal"}"#.utf8)
        expect(fixture.state.restore(partial) == nil, "a partial backup was refused")
        expect(fixture.state.inputMethod == .vni, "the file's setting was not restored")
        expect(fixture.state.toneStyle == .new, "a missing setting changed")
        expect(fixture.state.learnedWords == ["mass"], "missing learned words changed the list")
    }

    // AC-002: a backup from a version with Capitalize sentences restores the rest, and no capital follows.
    static func anOlderBackupWithCapitalsRestores() {
        let fixture = fixture()
        let older = Data(#"{"format": "Rustkey settings", "version": 1, "toneStyle": "new", "capitalizeSentences": true}"#.utf8)
        expect(fixture.state.restore(older) == nil, "a backup with capitalizeSentences was refused")
        expect(fixture.state.toneStyle == .new, "the rest of a backup with capitalizeSentences wasn't restored")
        vietkey_set_input_method(0)
        let typed = screen("da. bas ")
        expect(typed.hasSuffix(". bá "), "a backup with capitalizeSentences capitalizes: \(typed)")
    }

    static func invalidFilesChangeNothing() {
        let fixture = fixture()
        customize(fixture.state)
        let before = fixture.state.backup().encoded()
        let cases: [(String, String, SettingsBackupProblem)] = [
            ("not JSON", "tone style: new", .notABackup),
            ("no format", #"{"version": 1, "toneStyle": "old"}"#, .notABackup),
            ("another format", #"{"format": "Other", "version": 1, "toneStyle": "old"}"#, .notABackup),
            ("an unknown value", #"{"format": "Rustkey settings", "version": 1, "toneStyle": "old", "inputMethod": "qwerty"}"#, .notABackup),
            ("a wrong type", #"{"format": "Rustkey settings", "version": 1, "quickTelex": "yes"}"#, .notABackup),
            ("an unknown app language", #"{"format": "Rustkey settings", "version": 1, "apps": {"com.apple.Notes": "fr"}}"#, .notABackup),
            ("a refused abbreviation", #"{"format": "Rustkey settings", "version": 1, "toneStyle": "old", "abbreviations": [{"shortcut": "a b", "expansion": "x"}]}"#, .notABackup),
            ("a refused learned word", #"{"format": "Rustkey settings", "version": 1, "toneStyle": "old", "learnedWords": ["two words"]}"#, .notABackup),
            ("a shortcut without keys", #"{"format": "Rustkey settings", "version": 1, "switchShortcut": {"enabled": true, "keycode": -4, "modifiers": 0}}"#, .notABackup),
            ("version 0", #"{"format": "Rustkey settings", "version": 0, "toneStyle": "old"}"#, .notABackup),
            ("a newer version", #"{"format": "Rustkey settings", "version": 2, "toneStyle": "old"}"#, .newerVersion),
        ]
        for (name, text, problem) in cases {
            let result = fixture.state.restore(Data(text.utf8))
            expect(result == problem, "\(name): \(String(describing: result))")
            expect(fixture.state.backup().encoded() == before, "\(name) changed the settings")
        }
        for problem in [SettingsBackupProblem.notABackup, .unreadable, .newerVersion, .notSaved, .saveFailed] {
            expect(!problem.title.isEmpty && !problem.message.isEmpty, "no copy for \(problem)")
        }
    }

    static func savedFileIsPrivate() {
        let fixture = fixture()
        let url = fixture.directory.appendingPathComponent("Rustkey Settings.json")
        try? FileManager.default.createDirectory(at: fixture.directory, withIntermediateDirectories: true)
        do {
            try fixture.state.saveBackup(to: url)
        } catch {
            expect(false, "the backup was not saved: \(error)")
            return
        }
        let permissions = (try? FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions]) as? Int
        expect(permissions == 0o600, "permissions: \(String(format: "%o", permissions ?? 0))")
        let saved = try? Data(contentsOf: url)
        expect(saved == fixture.state.backup().encoded(), "the saved file is not the backup")

        // Saving over a file the user chose to replace: the backup, private, and nothing left beside it.
        let existing = fixture.directory.appendingPathComponent("Existing.json")
        FileManager.default.createFile(atPath: existing.path, contents: Data("old".utf8), attributes: [.posixPermissions: 0o644])
        do {
            try fixture.state.saveBackup(to: existing)
        } catch {
            expect(false, "replacing a file failed: \(error)")
        }
        let replaced = (try? FileManager.default.attributesOfItem(atPath: existing.path)[.posixPermissions]) as? Int
        expect(replaced == 0o600, "replaced permissions: \(String(format: "%o", replaced ?? 0))")
        expect((try? Data(contentsOf: existing)) == fixture.state.backup().encoded(), "the replaced file is not the backup")
        let leftovers = ((try? FileManager.default.contentsOfDirectory(atPath: fixture.directory.path)) ?? []).filter { $0.hasPrefix(".") }
        expect(leftovers.isEmpty, "temporary files left: \(leftovers)")

        // A folder that can't be written: the save throws and leaves nothing.
        let locked = fixture.directory.appendingPathComponent("locked", isDirectory: true)
        try? FileManager.default.createDirectory(at: locked, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o500])
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: locked.path) }
        var threw = false
        do {
            try fixture.state.saveBackup(to: locked.appendingPathComponent("Rustkey Settings.json"))
        } catch {
            threw = true
        }
        expect(threw, "saving into a read-only folder did not fail")
        expect(((try? FileManager.default.contentsOfDirectory(atPath: locked.path)) ?? ["?"]).isEmpty, "a failed save left a file")
    }

    // A file that can't be read, or is far larger than any backup, is refused before it is decoded.
    static func filesAreReadSafely() {
        let fixture = fixture()
        try? FileManager.default.createDirectory(at: fixture.directory, withIntermediateDirectories: true)
        let missing = fixture.directory.appendingPathComponent("missing.json")
        expect(SettingsBackup.data(at: missing) == .failure(.unreadable), "a missing file: \(SettingsBackup.data(at: missing))")
        let huge = fixture.directory.appendingPathComponent("huge.json")
        FileManager.default.createFile(atPath: huge.path, contents: nil)
        if let handle = try? FileHandle(forWritingTo: huge) {
            try? handle.truncate(atOffset: UInt64(SettingsBackup.maxSize + 1))
            try? handle.close()
        }
        expect(SettingsBackup.data(at: huge) == .failure(.notABackup), "a huge file was read")
        let closed = fixture.directory.appendingPathComponent("closed.json")
        FileManager.default.createFile(atPath: closed.path, contents: Data("{}".utf8), attributes: [.posixPermissions: 0])
        expect(SettingsBackup.data(at: closed) == .failure(.unreadable), "a file without read permission: \(SettingsBackup.data(at: closed))")
        let url = fixture.directory.appendingPathComponent("ok.json")
        try? fixture.state.saveBackup(to: url)
        expect((try? SettingsBackup.data(at: url).get()) == fixture.state.backup().encoded(), "a saved backup reads back differently")
    }
}
