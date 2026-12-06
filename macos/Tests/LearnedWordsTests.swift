import Foundation

@main
struct LearnedWordsTests {
    static func main() {
        var failures = 0
        failures += persistenceFailures()
        failures += learningRuleFailures()
        failures += failureModeFailures()
        failures += defaultDirectoryFailures()
        failures += removalFailures()
        failures += manualAddFailures()
        if failures > 0 {
            exit(1)
        }
        print("learned words tests: all cases pass")
    }

    static func freshDefaults() -> UserDefaults {
        let name = "dev.rustkey.learned-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    static func freshDirectory() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("rustkey-learned-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func typed(_ keycodes: [UInt16]) -> String? {
        var last: vietkey_result?
        for keycode in keycodes {
            last = vietkey_process_key(keycode, 0, 0)
        }
        guard let text = last?.text else {
            return nil
        }
        return String(cString: text)
    }

    static func persistenceFailures() -> Int {
        vietkey_init(0)
        let directory = freshDirectory()
        var failures = 0

        let state = AppState(defaults: freshDefaults(), learnedDirectory: directory)
        state.learn("rows")
        if state.learnedCount != 1 {
            print("FAIL the learned count is \(state.learnedCount)")
            failures += 1
        }
        if !FileManager.default.fileExists(atPath: directory.appendingPathComponent("learned_words.txt").path) {
            print("FAIL no learned_words.txt under the Application Support directory")
            failures += 1
        }
        // `rows` renders `rớ`; learned, it restores at word end.
        let first = typed([15, 31, 13, 1])
        if first != "rớ" {
            print("FAIL the pre-learning rendering is \(first ?? "nil")")
            failures += 1
        }
        let ended = vietkey_process_key(49, 0, 0)
        if ended.action != VIETKEY_REPLACE_AND_PASS || ended.text == nil
            || String(cString: ended.text!) != "rows" {
            print("FAIL the learned word was not restored")
            failures += 1
        }

        // A new AppState on the same directory loads and applies it.
        vietkey_init(0)
        let reloaded = AppState(defaults: freshDefaults(), learnedDirectory: directory)
        if reloaded.learnedCount != 1 {
            print("FAIL the learned word did not reload")
            failures += 1
        }
        _ = typed([15, 31, 13, 1])
        let restored = vietkey_process_key(49, 0, 0)
        if restored.action != VIETKEY_REPLACE_AND_PASS {
            print("FAIL the reloaded word did not reach the engine")
            failures += 1
        }

        reloaded.learn("rows")
        if reloaded.learnedCount != 1 {
            print("FAIL a duplicate was counted")
            failures += 1
        }

        reloaded.clearLearnedWords()
        if reloaded.learnedCount != 0 {
            print("FAIL clear kept the count")
            failures += 1
        }
        let clearedText = (try? String(
            contentsOf: directory.appendingPathComponent("learned_words.txt"),
            encoding: .utf8
        )) ?? ""
        if !clearedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            print("FAIL clear left words in the file")
            failures += 1
        }
        _ = typed([15, 31, 13, 1])
        let afterClear = vietkey_process_key(49, 0, 0)
        if afterClear.action == VIETKEY_REPLACE_AND_PASS {
            print("FAIL the cleared word still restores")
            failures += 1
        }
        return failures
    }

    static func learningRuleFailures() -> Int {
        var failures = 0
        let escape: UInt16 = 53
        if !Learning.shouldLearn(keycode: escape, action: VIETKEY_REPLACE) {
            print("FAIL an Escape replacement was not learned")
            failures += 1
        }
        if Learning.shouldLearn(keycode: escape, action: VIETKEY_PASS_THROUGH) {
            print("FAIL a pass-through Escape was learned")
            failures += 1
        }
        if Learning.shouldLearn(keycode: 0, action: VIETKEY_REPLACE) {
            print("FAIL a non-Escape replacement was learned")
            failures += 1
        }
        return failures
    }

    static func defaultDirectoryFailures() -> Int {
        let path = LearnedWords.defaultDirectory().path
        guard path.hasSuffix("Library/Application Support/Rustkey") else {
            print("FAIL default directory: \(path)")
            return 1
        }
        return 0
    }

    static func failureModeFailures() -> Int {
        vietkey_init(0)
        var failures = 0

        // A missing directory is created and the word persists.
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("rustkey-learned-\(UUID().uuidString)")
        let nested = root.appendingPathComponent("Rustkey")
        let state = AppState(defaults: freshDefaults(), learnedDirectory: nested)
        state.learn("rows")
        if state.learnedCount != 1
            || !FileManager.default.fileExists(
                atPath: nested.appendingPathComponent("learned_words.txt").path
            ) {
            print("FAIL a missing directory was not created")
            failures += 1
        }

        // Blank and duplicate lines collapse to one word.
        let lines = root.appendingPathComponent("lines")
        try? FileManager.default.createDirectory(at: lines, withIntermediateDirectories: true)
        try? "rows\nrows\n   \n".write(
            to: lines.appendingPathComponent("learned_words.txt"),
            atomically: true,
            encoding: .utf8
        )
        let fromLines = AppState(defaults: freshDefaults(), learnedDirectory: lines)
        if fromLines.learnedCount != 1 {
            print("FAIL blank/duplicate lines gave \(fromLines.learnedCount) words")
            failures += 1
        }

        // An unwritable path is a session no-op: nothing is learned or counted.
        let blocker = root.appendingPathComponent("blocker")
        try? Data().write(to: blocker)
        vietkey_init(0)
        let blocked = AppState(defaults: freshDefaults(), learnedDirectory: blocker)
        blocked.learn("rows")
        if blocked.learnedCount != 0 {
            print("FAIL an unwritable path still counted a word")
            failures += 1
        }
        _ = typed([15, 31, 13, 1])
        let space = vietkey_process_key(49, 0, 0)
        if space.action == VIETKEY_REPLACE_AND_PASS {
            print("FAIL an unwritable path still learned the word")
            failures += 1
        }

        // Clear that cannot persist reports failure instead of pretending.
        let protected = root.appendingPathComponent("protected")
        try? FileManager.default.createDirectory(at: protected, withIntermediateDirectories: true)
        try? "rows\n".write(
            to: protected.appendingPathComponent("learned_words.txt"),
            atomically: true,
            encoding: .utf8
        )
        try? FileManager.default.setAttributes(
            [.posixPermissions: 0o500],
            ofItemAtPath: protected.path
        )
        vietkey_init(0)
        let locked = AppState(defaults: freshDefaults(), learnedDirectory: protected)
        if locked.learnedCount != 1 {
            print("FAIL the protected file did not load")
            failures += 1
        }
        locked.clearLearnedWords()
        if locked.learnedCount != 1 {
            print("FAIL clear pretended to succeed on an unwritable directory")
            failures += 1
        }
        try? FileManager.default.setAttributes(
            [.posixPermissions: 0o700],
            ofItemAtPath: protected.path
        )
        return failures
    }

    static let rows: [UInt16] = [15, 31, 13, 1]
    static let mama: [UInt16] = [46, 0, 46, 0]

    static func restores(_ keycodes: [UInt16]) -> Bool {
        _ = typed(keycodes)
        return vietkey_process_key(49, 0, 0).action == VIETKEY_REPLACE_AND_PASS
    }

    static func savedWords(_ directory: URL) -> [String] {
        let text = (try? String(contentsOf: directory.appendingPathComponent("learned_words.txt"), encoding: .utf8)) ?? ""
        return text.split(separator: "\n").map(String.init)
    }

    static func removalFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }

        let directory = freshDirectory()
        let state = AppState(defaults: freshDefaults(), learnedDirectory: directory)
        state.learn("rows")
        state.learn("mama")
        expect(state.learnedWords == ["mama", "rows"], "the list is \(state.learnedWords)")

        state.removeLearnedWord("rows")
        expect(state.learnedWords == ["mama"], "after removing rows the list is \(state.learnedWords)")
        expect(state.learnedCount == 1, "after removing rows the count is \(state.learnedCount)")
        expect(savedWords(directory) == ["mama"], "after removing rows the file holds \(savedWords(directory))")
        expect(!restores(rows), "a removed word still restores")
        expect(restores(mama), "removing one word lost another")

        state.removeLearnedWord("mama")
        expect(state.learnedWords.isEmpty, "removing the last word left \(state.learnedWords)")
        expect(savedWords(directory).isEmpty, "removing the last word left \(savedWords(directory)) in the file")
        expect(!restores(mama), "the last removed word still restores")

        // A removal that cannot be saved keeps the word everywhere.
        let protected = freshDirectory()
        try? "rows\n".write(to: protected.appendingPathComponent("learned_words.txt"), atomically: true, encoding: .utf8)
        // Locked rather than read-only: saving makes the folder 0700 again first.
        try? FileManager.default.setAttributes([.immutable: true], ofItemAtPath: protected.path)
        vietkey_init(0)
        let locked = AppState(defaults: freshDefaults(), learnedDirectory: protected)
        locked.removeLearnedWord("rows")
        expect(locked.learnedWords == ["rows"], "an unsaved removal changed the list to \(locked.learnedWords)")
        expect(savedWords(protected) == ["rows"], "an unsaved removal changed the file")
        expect(restores(rows), "an unsaved removal reached the engine")
        try? FileManager.default.setAttributes([.immutable: false], ofItemAtPath: protected.path)
        return failures
    }

    static func manualAddFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }

        let directory = freshDirectory()
        let state = AppState(defaults: freshDefaults(), learnedDirectory: directory)
        expect(state.learn(" rows "), "adding rows was refused")
        expect(state.learnedWords == ["rows"], "after adding rows the list is \(state.learnedWords)")
        expect(savedWords(directory) == ["rows"], "after adding rows the file holds \(savedWords(directory))")
        expect(restores(rows), "an added word does not restore")

        for refused in ["two words", "   ", "", "tab\tword", "rồi", "rớ", "Đi", "o\u{0302}"] {
            expect(!state.learn(refused), "\"\(refused)\" was accepted")
        }
        expect(state.learnedWords == ["rows"], "a refused word changed the list to \(state.learnedWords)")
        expect(savedWords(directory) == ["rows"], "a refused word changed the file")
        return failures
    }
}
