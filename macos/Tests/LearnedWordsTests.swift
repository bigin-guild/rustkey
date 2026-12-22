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
        failures += markedWordFailures()
        failures += keepShownFailures()
        failures += acrossSettingsFailures()
        failures += escapeTwiceFailures()
        failures += escapeSettingFailures()
        failures += escapeSwitchReachesTheEngineFailures()
        failures += escapeForgetFailures()
        failures += rollbackMemoryFailures()
        failures += clearKeepsTheFilePrivateFailures()
        if failures > 0 {
            exit(1)
        }
        print("learned words tests: all cases pass")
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

    // eer, by keycode: it shows ể, and the English dictionary holds eer.
    static let eer: [UInt16] = [14, 14, 15]
    // aar, by keycode: it shows ẩ, which no list keeps, and the English dictionary holds aar.
    static let aar: [UInt16] = [0, 0, 15]

    static func markedWordFailures() -> Int {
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
        expect(restores(aar), "aar is kept before ẩ is learned")
        expect(!state.learn("ẩ"), "Add learned a word with marks, which reads like rows typed as rớ")
        expect(state.keepShown("ẩ"), "Keep as refused the shown ẩ")
        expect(state.learnedWords == ["ẩ"], "after adding ẩ the list is \(state.learnedWords)")
        expect(savedWords(directory) == ["ẩ"], "after adding ẩ the file holds \(savedWords(directory))")
        expect(!restores(aar), "a learned ẩ still ends as aar")

        let decomposed = "a\u{0302}\u{0309}"
        let other = freshDirectory()
        let pasted = AppState(defaults: freshDefaults(), learnedDirectory: other)
        expect(pasted.keepShown(decomposed), "a decomposed ẩ was refused")
        expect(pasted.learnedWords == ["ẩ"], "a decomposed ẩ is listed as \(pasted.learnedWords.map { Array($0.unicodeScalars) })")
        expect(savedWords(other) == ["ẩ"], "a decomposed ẩ is saved as \(savedWords(other).map { Array($0.unicodeScalars) })")
        expect(!restores(aar), "a decomposed ẩ does not keep aar's rendering")
        return failures
    }

    static func keepShownFailures() -> Int {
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
        expect(state.shownForm(of: "eer") == "ể", "eer shows \(String(describing: state.shownForm(of: "eer")))")
        expect(state.shownForm(of: "abc") == nil, "abc shows marks: \(String(describing: state.shownForm(of: "abc")))")
        expect(state.shownForm(of: "ể") == "ể", "a shown ể is not its own shown form")
        expect(state.shownForm(of: "e\u{0302}\u{0309}") == "ể", "a decomposed ể is not shown composed")
        expect(state.shownForm(of: "two words") == nil, "two words have a shown form")
        expect(!state.keepShown("abc"), "keys with no marks were kept as shown")
        expect(state.learnedWords.isEmpty && savedWords(directory).isEmpty, "a refused Keep as changed the list")
        expect(state.keepShown(" eer "), "Keep as refused eer")
        expect(state.learnedWords == ["ể"], "Keep as eer listed \(state.learnedWords)")
        expect(savedWords(directory) == ["ể"], "Keep as eer saved \(savedWords(directory))")
        expect(!restores(eer), "Keep as eer does not keep ể")

        // The latest choice wins: keys learned before give way to Keep as, and back.
        let conflict = AppState(defaults: freshDefaults(), learnedDirectory: freshDirectory())
        expect(conflict.learn("eer"), "learning the keys eer was refused")
        expect(conflict.keepShown("eer"), "Keep as after learning eer was refused")
        expect(conflict.learnedWords == ["ể"], "Keep as left the keys beside it: \(conflict.learnedWords)")
        expect(!restores(eer), "the learned keys still win over Keep as")
        expect(conflict.learn("eer"), "learning eer again was refused")
        expect(conflict.learnedWords == ["eer"], "learning the keys left the kept word beside them: \(conflict.learnedWords)")
        expect(restores(eer), "the kept word still wins over the keys learned after it")

        // Keep as on the word the field already shows drops every key sequence that types it.
        let shownConflict = AppState(defaults: freshDefaults(), learnedDirectory: freshDirectory())
        expect(shownConflict.learn("eer") && shownConflict.learn("rows"), "learning eer and rows was refused")
        expect(shownConflict.keepShown("ể"), "Keep as on a shown ể was refused")
        expect(shownConflict.learnedWords == ["ể", "rows"], "Keep as ể left other keys for it: \(shownConflict.learnedWords)")
        expect(!restores(eer), "keys learned before still win over a kept shown ể")

        // Return ends the word first, so ể shown while typing reaches the sheet as eer.
        let onReturn = AppState(defaults: freshDefaults(), learnedDirectory: freshDirectory())
        expect(onReturn.returnKeeps("eer", lastShown: "ể"), "Return on eer after ể was shown does not keep ể")
        expect(onReturn.returnKeeps("ể", lastShown: nil), "Return on a shown or pasted ể does not keep it")
        expect(!onReturn.returnKeeps("rows", lastShown: nil), "Return on rows keeps a shown form")
        expect(!onReturn.returnKeeps("eer", lastShown: nil), "Return on eer never shown as ể keeps it")
        expect(!onReturn.returnKeeps("rows", lastShown: "ể"), "Return on other keys keeps an older shown word")
        return failures
    }

    // Learned keys match at word end whatever the settings, so the latest choice wins across them too.
    static func acrossSettingsFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }

        let keep = AppState(defaults: freshDefaults(), learnedDirectory: freshDirectory())
        expect(keep.learn("eer"), "learning eer under Telex was refused")
        vietkey_set_input_method(1)
        expect(keep.keepShown("ể"), "Keep as ể under VNI was refused")
        expect(keep.learnedWords == ["ể"], "Keep as ể under VNI left the Telex keys: \(keep.learnedWords)")
        vietkey_set_input_method(0)
        expect(!restores(eer), "back in Telex the older keys still win over the kept ể")

        vietkey_init(0)
        let style = AppState(defaults: freshDefaults(), learnedDirectory: freshDirectory())
        expect(style.keepShown("hòa"), "Keep as hòa in the old style was refused")
        vietkey_set_tone_style(1)
        expect(style.learn("hoaf"), "learning hoaf in the new style was refused")
        expect(style.learnedWords == ["hoaf"], "Add hoaf in the new style left the kept hòa: \(style.learnedWords)")

        vietkey_init(0)
        let method = AppState(defaults: freshDefaults(), learnedDirectory: freshDirectory())
        expect(method.keepShown("ể"), "Keep as ể under Telex was refused")
        vietkey_set_input_method(1)
        expect(method.learn("eer"), "learning eer under VNI was refused")
        expect(method.learnedWords == ["eer"], "Add eer under VNI left the kept ể: \(method.learnedWords)")
        vietkey_set_input_method(0)
        expect(method.keepShown("ể") && method.learn("rows"), "Keep as ể then Add rows was refused")
        expect(method.learnedWords == ["ể", "rows"], "Add rows, which types no ể in any setting, dropped it: \(method.learnedWords)")
        return failures
    }

    // tieengs and vieetj, by keycode.
    static let tieengs: [UInt16] = [17, 34, 14, 14, 45, 5, 1]

    // One Escape can be a reflex (closing Spotlight or a dialog); the same word
    // rolled back twice is a choice.
    static func escapeTwiceFailures() -> Int {
        vietkey_init(0)
        let directory = freshDirectory()
        var failures = 0
        let state = AppState(defaults: freshDefaults(), learnedDirectory: directory)

        if state.escapeRolledBack("tieengs") {
            print("FAIL the first Escape learned tieengs")
            failures += 1
        }
        if state.learnedCount != 0 || !savedWords(directory).isEmpty {
            print("FAIL the first Escape stored \(state.learnedWords) / \(savedWords(directory))")
            failures += 1
        }
        if restores(tieengs) {
            print("FAIL the engine keeps tieengs after one Escape")
            failures += 1
        }
        if state.escapeRolledBack("vieetj") {
            print("FAIL the first Escape learned vieetj")
            failures += 1
        }
        if !state.escapeRolledBack("tieengs") {
            print("FAIL the second Escape of tieengs, with another word between, wasn't learned")
            failures += 1
        }
        if state.learnedWords != ["tieengs"] || savedWords(directory) != ["tieengs"] {
            print("FAIL after the second Escape: \(state.learnedWords) / \(savedWords(directory))")
            failures += 1
        }
        if !restores(tieengs) {
            print("FAIL the engine doesn't keep tieengs after the second Escape")
            failures += 1
        }

        // Words rolled back once are held in memory only.
        let relaunched = AppState(defaults: freshDefaults(), learnedDirectory: directory)
        if relaunched.escapeRolledBack("vieetj") {
            print("FAIL one Escape before a relaunch and one after learned vieetj")
            failures += 1
        }
        if relaunched.learnedWords != ["tieengs"] {
            print("FAIL after the relaunch: \(relaunched.learnedWords)")
            failures += 1
        }
        return failures
    }

    static func escapeSettingFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let defaults = freshDefaults()
        let state = AppState(defaults: defaults, learnedDirectory: freshDirectory())
        if !state.escapeRestores {
            print("FAIL Escape restores is off by default")
            failures += 1
        }
        state.setEscapeRestores(false)
        if state.escapeRestores || AppState(defaults: defaults, learnedDirectory: freshDirectory()).escapeRestores {
            print("FAIL turning Escape restores off didn't take or didn't persist")
            failures += 1
        }
        state.setEscapeRestores(true)
        if !AppState(defaults: defaults, learnedDirectory: freshDirectory()).escapeRestores {
            print("FAIL turning Escape restores back on didn't persist")
            failures += 1
        }
        return failures
    }

    // The saved switch reaches the engine at launch, and a change reaches it at once.
    static func escapeSwitchReachesTheEngineFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let defaults = freshDefaults()
        defaults.set(false, forKey: "rustkey.escapeRestores")
        let state = AppState(defaults: defaults, learnedDirectory: freshDirectory())
        func escapeAfterVieej() -> vietkey_action {
            for keycode: UInt16 in [9, 34, 14, 14, 38] {
                _ = vietkey_process_key(keycode, 0, 0)
            }
            let action = vietkey_process_key(53, 0, 0).action
            _ = vietkey_process_key(49, 0, 0)
            return action
        }
        if escapeAfterVieej() != VIETKEY_PASS_THROUGH {
            print("FAIL Escape rolled back with the switch saved as off")
            failures += 1
        }
        state.setEscapeRestores(true)
        if escapeAfterVieej() == VIETKEY_PASS_THROUGH {
            print("FAIL Escape didn't roll back once the switch was turned on")
            failures += 1
        }
        return failures
    }

    // Clear and turning the switch off forget the words rolled back once; a failed
    // save keeps the roll-back; at most the last 100 words are held.
    static func escapeForgetFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let state = AppState(defaults: freshDefaults(), learnedDirectory: freshDirectory())

        state.escapeRolledBack("tieengs")
        state.clearLearnedWords()
        if state.escapeRolledBack("tieengs") {
            print("FAIL one Escape after Clear learned a word rolled back before it")
            failures += 1
        }
        state.setEscapeRestores(false)
        state.setEscapeRestores(true)
        if state.escapeRolledBack("tieengs") {
            print("FAIL one Escape after turning the switch off and on learned a word")
            failures += 1
        }

        let root = freshDirectory()
        let path = root.appendingPathComponent("blocked")
        try? Data().write(to: path)
        let blocked = AppState(defaults: freshDefaults(), learnedDirectory: path)
        blocked.escapeRolledBack("vieetj")
        if blocked.escapeRolledBack("vieetj") {
            print("FAIL a second Escape learned a word whose save failed")
            failures += 1
        }
        try? FileManager.default.removeItem(at: path)
        try? FileManager.default.createDirectory(at: path, withIntermediateDirectories: true)
        if !blocked.escapeRolledBack("vieetj") {
            print("FAIL a failed save lost the earlier roll-back")
            failures += 1
        }

        let capped = AppState(defaults: freshDefaults(), learnedDirectory: freshDirectory())
        for index in 0...100 {
            capped.escapeRolledBack("word\(index)")
        }
        if capped.escapeRolledBack("word0") {
            print("FAIL the oldest of 101 roll-backs was still held")
            failures += 1
        }
        if !capped.escapeRolledBack("word100") {
            print("FAIL the newest of 101 roll-backs was dropped")
            failures += 1
        }
        return failures
    }

    static func rollbackMemoryFailures() -> Int {
        var failures = 0
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }
        var memory = RollbackMemory()
        var learned: [String] = []
        let learn: (String) -> Bool = { learned.append($0); return true }
        expect(!memory.rolledBack("tieengs", learn: learn) && learned.isEmpty, "the first Escape learned \(learned)")
        expect(!memory.rolledBack("vieetj", learn: learn) && learned.isEmpty, "a first Escape over other keys learned \(learned)")
        expect(memory.rolledBack("tieengs", learn: learn) && learned == ["tieengs"], "the second Escape learned \(learned)")
        expect(!memory.rolledBack("tieengs", learn: learn) && learned == ["tieengs"], "an Escape after the word was learned counted as a second one")

        var asked = 0
        expect(!memory.rolledBack("vieetj", learn: { _ in asked += 1; return false }), "a save that failed was reported as learned")
        expect(asked == 1, "the second Escape asked to learn \(asked) time(s)")
        expect(memory.rolledBack("vieetj", learn: learn), "a failed save lost the earlier Escape")

        _ = memory.rolledBack("ddi", learn: learn)
        memory.forget()
        expect(!memory.rolledBack("ddi", learn: learn), "an Escape after forget() counted as a second one")

        var capped = RollbackMemory()
        for index in 0...100 {
            _ = capped.rolledBack("word\(index)", learn: learn)
        }
        expect(capped.rolledBack("word1", learn: learn), "the second oldest of 101 roll-backs was dropped")
        expect(capped.rolledBack("word100", learn: learn), "the newest of 101 roll-backs was dropped")
        expect(!capped.rolledBack("word0", learn: learn), "the oldest of 101 roll-backs was still held")
        return failures
    }

    static func clearKeepsTheFilePrivateFailures() -> Int {
        vietkey_init(0)
        let directory = freshDirectory()
        let file = directory.appendingPathComponent("learned_words.txt")
        func mode() -> Int? {
            (try? FileManager.default.attributesOfItem(atPath: file.path))?[.posixPermissions] as? Int
        }
        var failures = 0

        let state = AppState(defaults: freshDefaults(), learnedDirectory: directory)
        state.learn("rows")
        failures += check(mode() == 0o600, "a saved list has mode \(String(describing: mode().map { String($0, radix: 8) }))")
        // A file some other copy left open to others is closed by Clear, as by a save.
        try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.path)
        state.clearLearnedWords()
        failures += check(state.learnedCount == 0, "clear left \(state.learnedCount) words")
        failures += check((try? Data(contentsOf: file))?.isEmpty == true, "the cleared file is not empty")
        failures += check(mode() == 0o600, "a cleared list has mode \(String(describing: mode().map { String($0, radix: 8) }))")

        // A list that was never saved gets no file from Clear.
        let empty = freshDirectory()
        AppState(defaults: freshDefaults(), learnedDirectory: empty).clearLearnedWords()
        failures += check(
            !FileManager.default.fileExists(atPath: empty.appendingPathComponent("learned_words.txt").path),
            "clear made a file for a list that was never saved"
        )
        return failures
    }
}
