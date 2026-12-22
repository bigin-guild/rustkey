import Foundation

// Run with one case name: editsPersist, importAndExport, failuresKeepTheList, restoreDefaultsFailure,
// restoreDefaultsFailureAfterFailedSave.
@main
struct AbbreviationsTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func main() {
        switch CommandLine.arguments.dropFirst().first {
        case "editsPersist": editsPersist()
        case "importAndExport": importAndExport()
        case "failuresKeepTheList": failuresKeepTheList()
        case "restoreDefaultsFailure": restoreDefaultsFailure()
        case "restoreDefaultsFailureAfterFailedSave": restoreDefaultsFailureAfterFailedSave()
        case "all":
            editsPersist()
            importAndExport()
            failuresKeepTheList()
            restoreDefaultsFailure()
            restoreDefaultsFailureAfterFailedSave()
        default:
            print("usage: abbreviations-tests <case>|all")
            exit(2)
        }
        if failures > 0 {
            exit(1)
        }
        print("abbreviations tests: all cases pass")
    }

    static let keycodes: [Character: UInt16] = ["b": 11, "c": 8, "v": 9, "n": 45, "x": 7, "z": 6]

    /// What a word end injects for `keys`, or nil when the word stands.
    static func expansion(_ keys: String) -> String? {
        for key in keys {
            _ = vietkey_process_key(keycodes[key]!, 0, 0)
        }
        let result = vietkey_process_key(49, 0, 0)
        guard result.action != VIETKEY_PASS_THROUGH, let text = result.text else {
            return nil
        }
        return String(cString: text)
    }

    static func freshDirectory() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("rustkey-abbreviations-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func makeState(_ directory: URL?) -> AppState {
        vietkey_init(0)
        let name = "dev.rustkey.abbreviation-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return AppState(defaults: defaults, abbreviationsDirectory: directory)
    }

    /// Imports `text` the way Settings does: from a file.
    static func importText(_ state: AppState, _ text: String) -> Bool {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("rustkey-import-\(UUID().uuidString).tsv")
        defer { try? FileManager.default.removeItem(at: file) }
        do {
            try Data(text.utf8).write(to: file)
        } catch {
            expect(false, "the file to import could not be written: \(error)")
        }
        return state.importAbbreviations(contentsOf: file)
    }

    static func value(_ state: AppState, _ shortcut: String) -> String? {
        state.abbreviations.first { $0.shortcut == shortcut }?.expansion
    }

    static func editsPersist() {
        let directory = freshDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("abbreviations.tsv")

        let state = makeState(directory)
        expect(value(state, "vn") == "Việt Nam", "the list doesn't start from the built-ins: \(state.abbreviations.prefix(3))")
        let builtinCount = state.abbreviations.count
        expect(builtinCount == 16, "built-in count \(builtinCount)")
        expect(!FileManager.default.fileExists(atPath: file.path), "a file was written before any change")

        expect(state.addAbbreviation(shortcut: "bc", expansion: "báo cáo"), "adding bc failed")
        expect(expansion("bc") == "báo cáo", "bc expands to \(String(describing: expansion("bc")))")
        expect(FileManager.default.fileExists(atPath: file.path), "adding wrote no file")
        let mode = (try? FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions]) as? Int
        expect(mode == 0o600, "file mode \(String(describing: mode))")

        expect(state.addAbbreviation(shortcut: "bc", expansion: "bán chạy"), "replacing bc failed")
        expect(value(state, "bc") == "bán chạy" && state.abbreviations.count == builtinCount + 1, "bc not replaced in place")
        state.removeAbbreviation("vn")
        expect(value(state, "vn") == nil, "vn still listed")
        expect(expansion("vn") == nil, "a removed vn still expands")
        expect(state.abbreviationProblem == nil, "a problem after good edits: \(String(describing: state.abbreviationProblem))")

        let relaunched = makeState(directory)
        expect(value(relaunched, "bc") == "bán chạy", "bc not read back")
        expect(value(relaunched, "vn") == nil, "vn came back after a relaunch")
        expect(expansion("bc") == "bán chạy", "the relaunched engine doesn't expand bc")
        expect(expansion("vn") == nil, "the relaunched engine expands vn")

        relaunched.restoreDefaultAbbreviations()
        expect(relaunched.abbreviations.count == builtinCount && value(relaunched, "vn") == "Việt Nam", "defaults not restored")
        expect(expansion("vn") == "Việt Nam", "vn doesn't expand after Restore Defaults")
        let again = makeState(directory)
        expect(value(again, "bc") == nil && value(again, "vn") == "Việt Nam", "Restore Defaults didn't persist")

        // No folder (tests, a build without one) keeps the list in memory only.
        let memory = makeState(nil)
        expect(memory.addAbbreviation(shortcut: "bc", expansion: "báo cáo"), "an in-memory add failed")
        expect(expansion("bc") == "báo cáo", "the in-memory list isn't applied")
    }

    static func importAndExport() {
        let directory = freshDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let state = makeState(directory)
        let builtinCount = state.abbreviations.count

        expect(importText(state, "# a friend's list\nbc\tbáo cáo\nvn\tVN!\n"), "a valid import failed")
        expect(value(state, "bc") == "báo cáo", "bc not imported")
        expect(value(state, "vn") == "VN!", "the file's vn didn't win")
        expect(value(state, "ko") == "không", "an entry the file lacks was dropped")
        expect(state.abbreviations.count == builtinCount + 1, "count after import \(state.abbreviations.count)")
        expect(expansion("vn") == "VN!", "the engine didn't take the import")

        let before = state.abbreviations
        expect(!importText(state, "xx\tok\nb c\tbad\n"), "an invalid import succeeded")
        expect(state.abbreviationProblem == .invalidImport(line: 2), "problem: \(String(describing: state.abbreviationProblem))")
        expect(state.abbreviations == before, "an invalid import changed the list")
        expect(expansion("xx") == nil, "an invalid import reached the engine")

        // A file from Windows or a spreadsheet: CRLF endings and a blank line holding a tab.
        expect(importText(state, "ck\tchuyển khoản\r\nxx\tbáo cáo\r\n\t\r\n"), "a CRLF import failed: \(String(describing: state.abbreviationProblem))")
        expect(value(state, "ck") == "chuyển khoản" && value(state, "xx") == "báo cáo", "CRLF rows: \(state.abbreviations.suffix(3))")
        expect(!state.abbreviations.contains { $0.shortcut.isEmpty || $0.expansion.contains("\r") }, "a CRLF import left a blank or \\r entry")
        expect(expansion("xx") == "báo cáo", "the engine and the list disagree after a CRLF import")

        // Text after a NUL is still checked: C strings would stop at it.
        let beforeNul = state.abbreviations
        expect(!importText(state, "bc\tx\n\u{0}zz z\tbad\nbc\tdup\n"), "an import with a NUL succeeded")
        expect(state.abbreviations == beforeNul, "an import with a NUL changed the list")
        expect(!state.addAbbreviation(shortcut: "nn", expansion: "a\u{0}b"), "an expansion with a NUL was added")
        expect(state.abbreviationProblem == .invalidEntry, "NUL entry problem: \(String(describing: state.abbreviationProblem))")
        // An entry whose text would read back differently is refused, never silently dropped or split.
        let beforeOdd = state.abbreviations
        expect(!state.addAbbreviation(shortcut: "#bc", expansion: "x"), "a # shortcut was reported added")
        expect(state.abbreviationProblem == .invalidEntry, "# shortcut problem: \(String(describing: state.abbreviationProblem))")
        for broken in ["a\nzz\tb", "dòng một\r\ndòng hai", "a\rb"] {
            expect(!state.addAbbreviation(shortcut: "nn", expansion: broken), "an expansion with a line break was added: \(broken.debugDescription)")
            expect(state.abbreviationProblem == .lineBreak, "line break problem: \(String(describing: state.abbreviationProblem))")
        }
        expect(state.abbreviations == beforeOdd, "an odd entry changed the list")
        expect(expansion("nn") == nil, "an expansion with a line break reached the engine")
        expect(expansion("zz") == nil, "an embedded line reached the engine")

        // The sheet's notices go when it closes; a lasting problem stays.
        state.clearAbbreviationNotice()
        expect(state.abbreviationProblem == nil, "the sheet's notice outlived the sheet")

        let exported = state.exportAbbreviations()
        let other = freshDirectory()
        defer { try? FileManager.default.removeItem(at: other) }
        let second = makeState(other)
        expect(importText(second, exported), "the export doesn't import")
        expect(second.abbreviations == state.abbreviations, "export then import differs: \(second.abbreviations) vs \(state.abbreviations)")
        expect(second.abbreviationProblem == nil, "a good import left a problem shown")
    }

    static func failuresKeepTheList() {
        let directory = freshDirectory()
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory.path)
            try? FileManager.default.removeItem(at: directory)
        }
        let state = makeState(directory)
        let before = state.abbreviations
        try? FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: directory.path)
        expect(!state.addAbbreviation(shortcut: "bc", expansion: "báo cáo"), "an unsaved add reported success")
        expect(state.abbreviations == before, "an unsaved add changed the list")
        expect(state.abbreviationProblem == .notSaved, "problem: \(String(describing: state.abbreviationProblem))")
        expect(expansion("bc") == nil, "an unsaved add reached the engine")
        state.removeAbbreviation("vn")
        expect(value(state, "vn") == "Việt Nam" && expansion("vn") == "Việt Nam", "an unsaved remove took effect")
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory.path)
        expect(state.addAbbreviation(shortcut: "bc", expansion: "báo cáo"), "add after the folder is writable again")
        expect(state.abbreviationProblem == nil, "the problem outlived a good save")

        let corrupt = freshDirectory()
        defer { try? FileManager.default.removeItem(at: corrupt) }
        let file = corrupt.appendingPathComponent("abbreviations.tsv")
        let text = "bc\tbáo cáo\nbad line\n"
        try? Data(text.utf8).write(to: file)
        let fallback = makeState(corrupt)
        expect(fallback.abbreviationProblem == .unreadableFile(line: 2), "problem: \(String(describing: fallback.abbreviationProblem))")
        expect(value(fallback, "vn") == "Việt Nam" && value(fallback, "bc") == nil, "a bad file didn't fall back to the built-ins")
        expect(expansion("vn") == "Việt Nam", "the engine lost the built-ins")
        expect((try? String(contentsOf: file, encoding: .utf8)) == text, "the bad file was rewritten")
        fallback.clearAbbreviationNotice()
        expect(fallback.abbreviationProblem == .unreadableFile(line: 2), "closing the sheet hid the unreadable-file problem")
        expect(!fallback.addAbbreviation(shortcut: "đt", expansion: "điện thoại"), "a non-ASCII shortcut was added")
        expect(!importText(fallback, "b c\tbad\n"), "a bad import succeeded")
        fallback.clearAbbreviationNotice()
        expect(fallback.abbreviationProblem == .unreadableFile(line: 2), "a refused entry then closing the sheet hid the file problem: \(String(describing: fallback.abbreviationProblem))")
        // A failed save while the file is unreadable keeps both problems.
        try? FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: corrupt.path)
        expect(!fallback.addAbbreviation(shortcut: "nn", expansion: "nắng"), "an add into a read-only folder succeeded")
        expect(fallback.abbreviationProblem == .notSavedUnreadable(line: 2), "unsaved and unreadable: \(String(describing: fallback.abbreviationProblem))")
        expect(!fallback.addAbbreviation(shortcut: "nn", expansion: "nắng"), "a second add into a read-only folder succeeded")
        fallback.clearAbbreviationNotice()
        expect(fallback.abbreviationProblem == .notSavedUnreadable(line: 2), "closing the sheet hid both problems: \(String(describing: fallback.abbreviationProblem))")
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: corrupt.path)
        // An older backup is the user's text too: it is kept.
        let olderBackup = corrupt.appendingPathComponent("abbreviations.tsv.bak")
        try? Data("older\tbackup\n".utf8).write(to: olderBackup)
        expect(fallback.addAbbreviation(shortcut: "nn", expansion: "nắng"), "an edit after a bad file failed")
        expect((try? String(contentsOf: olderBackup, encoding: .utf8)) == "older\tbackup\n", "an older abbreviations.tsv.bak was overwritten")
        let names = (try? FileManager.default.contentsOfDirectory(atPath: corrupt.path)) ?? []
        let kept = names.filter { $0.hasPrefix("abbreviations.tsv.bak") && $0 != "abbreviations.tsv.bak" }
        expect(kept.count == 1 && (try? String(contentsOf: corrupt.appendingPathComponent(kept[0]), encoding: .utf8)) == text,
               "the bad file wasn't kept beside the older backup: \(names)")
        expect(fallback.abbreviationProblem == nil, "the problem outlived the save")

        // The user deletes the bad file after the warning: edits still save.
        let removed = freshDirectory()
        defer { try? FileManager.default.removeItem(at: removed) }
        try? Data("bad line\n".utf8).write(to: removed.appendingPathComponent("abbreviations.tsv"))
        let afterDelete = makeState(removed)
        try? FileManager.default.removeItem(at: removed.appendingPathComponent("abbreviations.tsv"))
        expect(afterDelete.addAbbreviation(shortcut: "bc", expansion: "báo cáo"), "an edit after the bad file was deleted failed: \(String(describing: afterDelete.abbreviationProblem))")
        expect(afterDelete.abbreviationProblem == nil, "a problem after the bad file was deleted and an edit saved")

        // Not saved is lasting too: a refused entry and closing the sheet bring it back.
        let readOnly = freshDirectory()
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: readOnly.path)
            try? FileManager.default.removeItem(at: readOnly)
        }
        let locked = makeState(readOnly)
        try? FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: readOnly.path)
        expect(!locked.addAbbreviation(shortcut: "bc", expansion: "báo cáo"), "an add into a read-only folder succeeded")
        expect(!locked.addAbbreviation(shortcut: "b c", expansion: "x"), "a bad shortcut was added")
        locked.clearAbbreviationNotice()
        expect(locked.abbreviationProblem == .notSaved, "closing the sheet hid 'not saved': \(String(describing: locked.abbreviationProblem))")

        let binary = freshDirectory()
        defer { try? FileManager.default.removeItem(at: binary) }
        try? Data([0xFF, 0xFE, 0x00, 0x41]).write(to: binary.appendingPathComponent("abbreviations.tsv"))
        let notText = makeState(binary)
        expect(notText.abbreviationProblem == .unreadableFile(line: 0), "non-UTF-8 problem: \(String(describing: notText.abbreviationProblem))")
        expect(value(notText, "vn") == "Việt Nam", "non-UTF-8 file didn't fall back")
    }

    /// A built-in list that fails to parse says why, never an older problem.
    static func restoreDefaultsFailure() {
        let directory = freshDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let state = makeState(directory)
        expect(state.addAbbreviation(shortcut: "bc", expansion: "báo cáo"), "adding bc failed")
        let before = state.abbreviations
        expect(!importText(state, "bad line\n"), "a bad import succeeded")
        expect(state.abbreviationProblem == .invalidImport(line: 1), "stale problem: \(String(describing: state.abbreviationProblem))")
        expect(!state.restoreDefaultAbbreviations(from: "bad line\n"), "a broken built-in list was restored")
        expect(state.abbreviations == before && value(state, "bc") == "báo cáo", "a broken built-in list changed the list")
        expect(state.abbreviationProblem == .notSaved, "broken built-ins: \(String(describing: state.abbreviationProblem))")
        state.clearAbbreviationNotice()
        expect(state.abbreviationProblem == nil, "the notice outlived the sheet: \(String(describing: state.abbreviationProblem))")

        let corrupt = freshDirectory()
        defer { try? FileManager.default.removeItem(at: corrupt) }
        try? Data("bc\tbáo cáo\nbad line\n".utf8).write(to: corrupt.appendingPathComponent("abbreviations.tsv"))
        let fallback = makeState(corrupt)
        expect(!fallback.restoreDefaultAbbreviations(from: "bad line\n"), "a broken built-in list was restored over a bad file")
        expect(fallback.abbreviationProblem == .notSavedUnreadable(line: 2), "broken built-ins, bad file: \(String(describing: fallback.abbreviationProblem))")
        fallback.clearAbbreviationNotice()
        expect(fallback.abbreviationProblem == .unreadableFile(line: 2), "closing the sheet hid the file problem: \(String(describing: fallback.abbreviationProblem))")
    }

    static func restoreDefaultsFailureAfterFailedSave() {
        let corrupt = freshDirectory()
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: corrupt.path)
            try? FileManager.default.removeItem(at: corrupt)
        }
        try? Data("bc\tbáo cáo\nbad line\n".utf8).write(to: corrupt.appendingPathComponent("abbreviations.tsv"))
        let state = makeState(corrupt)
        try? FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: corrupt.path)
        expect(!state.addAbbreviation(shortcut: "nn", expansion: "nắng"), "an add into a read-only folder succeeded")
        expect(state.abbreviationProblem == .notSavedUnreadable(line: 2), "unsaved and unreadable: \(String(describing: state.abbreviationProblem))")
        let before = state.abbreviations
        expect(!state.restoreDefaultAbbreviations(from: "bad line\n"), "a broken built-in list was restored after a failed save")
        expect(state.abbreviations == before, "a broken built-in list changed the list")
        expect(state.abbreviationProblem == .notSavedUnreadable(line: 2), "broken built-ins after a failed save: \(String(describing: state.abbreviationProblem))")
        state.clearAbbreviationNotice()
        expect(state.abbreviationProblem == .notSavedUnreadable(line: 2), "closing the sheet hid both problems: \(String(describing: state.abbreviationProblem))")
    }
}
