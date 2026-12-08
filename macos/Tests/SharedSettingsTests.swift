import Foundation

@main
struct SharedSettingsTests {
    static func main() {
        var failures = 0
        failures += engineSettingsFailures()
        failures += noticeFailures()
        failures += learnedWordFailures()
        failures += abbreviationFailures()
        failures += readOnlyFailures()
        if failures > 0 {
            exit(1)
        }
        print("shared settings tests: all cases pass")
    }

    static func fresh() -> (UserDefaults, String) {
        let name = "dev.rustkey.shared-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return (defaults, name)
    }

    static func freshDirectory() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("rustkey-shared-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func typed(_ keycodes: [UInt16]) -> String? {
        var last: vietkey_result?
        for keycode in keycodes {
            last = vietkey_process_key(keycode, 0, 0)
        }
        return last?.text.map { String(cString: $0) }
    }

    // AC-011: what Rustkey saved, a fresh engine (the input method's) types with.
    static func engineSettingsFailures() -> Int {
        var failures = 0
        let (defaults, _) = fresh()
        let directory = freshDirectory()
        vietkey_init(0)
        let state = AppState(defaults: defaults, learnedDirectory: directory, abbreviationsDirectory: directory)
        state.settingsChanged = {}
        state.setInputMethod(.vni)
        state.setToneStyle(.new)

        vietkey_init(0)
        _ = SharedSettings.load(defaults: defaults, directory: directory)
        // VNI: o, a, 2 (huyền) → "oà" with the new tone style; the old style gives "òa".
        let word = typed([31, 0, 19])
        if word != "oà" {
            print("FAIL VNI and the new tone style did not reach the engine: \(word ?? "nil")")
            failures += 1
        }

        vietkey_init(0)
        state.setMode(.english)
        _ = SharedSettings.load(defaults: defaults, directory: directory)
        if let word = typed([31, 0, 19]) {
            print("FAIL English mode did not reach the engine: \(word)")
            failures += 1
        }
        return failures
    }

    // Every change Rustkey makes is announced so the input method re-reads.
    static func noticeFailures() -> Int {
        var failures = 0
        let (defaults, _) = fresh()
        let directory = freshDirectory()
        vietkey_init(0)
        let state = AppState(defaults: defaults, learnedDirectory: directory, abbreviationsDirectory: directory)
        var notices = 0
        state.settingsChanged = { notices += 1 }
        let changes: [(String, () -> Void)] = [
            ("input method", { state.setInputMethod(.vni) }),
            ("tone style", { state.setToneStyle(.new) }),
            ("capitalize", { state.setCapitalizeSentences(true) }),
            ("quick telex", { state.setQuickTelex(true) }),
            ("quick consonants", { state.setQuickConsonants(true) }),
            ("escape restores", { state.setEscapeRestores(false) }),
            ("mode", { state.setMode(.english) }),
            ("learned word", { state.learn("rows") }),
            ("abbreviation", { state.addAbbreviation(shortcut: "kk", expansion: "không") }),
        ]
        for (name, change) in changes {
            notices = 0
            change()
            if notices != 1 {
                print("FAIL \(name) announced \(notices)")
                failures += 1
            }
        }
        return failures
    }

    // A word the input method learns reaches Rustkey's list and engine.
    static func learnedWordFailures() -> Int {
        var failures = 0
        let (defaults, _) = fresh()
        let directory = freshDirectory()
        vietkey_init(0)
        let state = AppState(defaults: defaults, learnedDirectory: directory, abbreviationsDirectory: directory)
        state.settingsChanged = {}

        let other = LearnedWords(directory: directory)
        other.add("rows")
        state.reloadLearnedWords()
        if state.learnedWords != ["rows"] {
            print("FAIL Rustkey did not reload the learned word: \(state.learnedWords)")
            failures += 1
        }

        vietkey_init(0)
        let learned = SharedSettings.load(defaults: defaults, directory: directory)
        if learned.words != ["rows"] {
            print("FAIL the input method did not load the learned word: \(learned.words)")
            failures += 1
        }
        // r o w s Space: a learned word stays as typed instead of "rơs".
        let restored = typed([15, 31, 13, 1, 49])
        if restored != "rows" {
            print("FAIL the learned word did not reach the engine: \(restored ?? "nil")")
            failures += 1
        }
        return failures
    }

    static func abbreviationFailures() -> Int {
        let (defaults, _) = fresh()
        let directory = freshDirectory()
        vietkey_init(0)
        let state = AppState(defaults: defaults, learnedDirectory: directory, abbreviationsDirectory: directory)
        state.settingsChanged = {}
        state.addAbbreviation(shortcut: "kk", expansion: "không")

        vietkey_init(0)
        _ = SharedSettings.load(defaults: defaults, directory: directory)
        let word = typed([40, 40, 49])
        guard word == "không" else {
            print("FAIL the abbreviation did not reach the engine: \(word ?? "nil")")
            return 1
        }
        return 0
    }

    // The input method reads Rustkey's settings and never writes them.
    static func readOnlyFailures() -> Int {
        let (defaults, name) = fresh()
        let directory = freshDirectory()
        defaults.set("vni", forKey: "rustkey.inputMethod")
        let before = NSDictionary(dictionary: defaults.persistentDomain(forName: name) ?? [:])
        let filesBefore = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        vietkey_init(0)
        _ = SharedSettings.load(defaults: defaults, directory: directory)
        let after = NSDictionary(dictionary: defaults.persistentDomain(forName: name) ?? [:])
        let filesAfter = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        guard before == after, filesBefore == filesAfter else {
            print("FAIL loading wrote: \(before) → \(after), \(filesBefore) → \(filesAfter)")
            return 1
        }
        return 0
    }
}
