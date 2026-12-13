import Foundation

@main
struct InputControllerTests {
    final class FakeClient: TextClient {
        var bundleID: String?
        var caret: Int
        var selection = 0
        var inserts: [(String, NSRange)] = []

        init(bundleID: String?, caret: Int) {
            self.bundleID = bundleID
            self.caret = caret
        }

        func selectedRange() -> NSRange {
            NSRange(location: caret, length: selection)
        }

        func insert(_ text: String, replacing range: NSRange) {
            inserts.append((text, range))
        }
    }

    static let keys: [Character: UInt16] = ["v": 9, "i": 34, "e": 14, "j": 38, "s": 1, "a": 0, "n": 45, "h": 4, "x": 7, "p": 35, "t": 17, "g": 5]

    static func main() {
        var failures = 0
        failures += oneInsertFailures()
        failures += suggestionFailures()
        failures += passThroughFailures()
        failures += noCaretFailures()
        failures += readsNoTextFailures()
        failures += oneLetterBufferFailures()
        failures += olderRustkeyFailures()
        failures += caretMovedFailures()
        failures += clickToLastCaretFailures()
        failures += selectAllFailures()
        failures += webKitAppFailures()
        if failures > 0 {
            exit(1)
        }
        print("input controller tests: all cases pass")
    }

    /// Types `word` key by key the way a field would hold it: a passed key moves the caret by one.
    static func type(_ word: String, into client: FakeClient, handler: InputKeyHandler) -> [Bool] {
        word.map { letter in
            let ch = letter.unicodeScalars.first!.value
            let consumed = handler.handle(keycode: keys[letter]!, character: ch, flags: 0, client: client)
            if !consumed {
                client.caret += 1
            }
            return consumed
        }
    }

    // AC-005: one insert over exactly the changed letters, the caret's own text untouched.
    static func oneInsertFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let handler = InputKeyHandler(secure: { false })
        let client = FakeClient(bundleID: "com.google.Chrome", caret: 10)
        let consumed = type("viee", into: client, handler: handler)
        let expected = [(String, NSRange)](arrayLiteral: ("ê", NSRange(location: 12, length: 1)))
        if consumed != [false, false, false, true] || !same(client.inserts, expected) {
            print("FAIL viee: consumed \(consumed), inserts \(client.inserts)")
            failures += 1
        }
        client.inserts.removeAll()
        _ = handler.handle(keycode: 38, character: "j".unicodeScalars.first!.value, flags: 0, client: client)
        if !same(client.inserts, [("ệ", NSRange(location: 12, length: 1))]) {
            print("FAIL viêj: \(client.inserts)")
            failures += 1
        }
        return failures
    }

    // A selected suggestion after the caret (the address bar's inline autocomplete) goes with
    // the replaced letters, as a typed key replaces a selection: Chrome keeps it as text otherwise.
    static func suggestionFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let handler = InputKeyHandler(secure: { false })
        let bar = FakeClient(bundleID: "com.microsoft.edgemac", caret: 0)
        _ = type("vie", into: bar, handler: handler)
        bar.selection = 5
        _ = handler.handle(keycode: 14, character: "e".unicodeScalars.first!.value, flags: 0, client: bar)
        if !same(bar.inserts, [("ê", NSRange(location: 2, length: 6))]) {
            print("FAIL suggestion while typing: \(bar.inserts)")
            failures += 1
        }

        vietkey_init(0)
        let ended = FakeClient(bundleID: "com.google.Chrome", caret: 0)
        _ = type("vn", into: ended, handler: handler)
        ended.selection = 11
        _ = handler.handle(keycode: 49, character: 32, flags: 0, client: ended)
        if !same(ended.inserts, [("Việt Nam", NSRange(location: 0, length: 13))]) {
            print("FAIL suggestion at the word end: \(ended.inserts)")
            failures += 1
        }
        return failures
    }

    // AC-007: English, Secure Input, another app and a plain key insert nothing.
    static func passThroughFailures() -> Int {
        var failures = 0
        vietkey_init(0)
        vietkey_set_mode(1)
        let english = FakeClient(bundleID: "com.google.Chrome", caret: 0)
        let handler = InputKeyHandler(secure: { false })
        if type("viee", into: english, handler: handler).contains(true) || !english.inserts.isEmpty {
            print("FAIL English inserted \(english.inserts)")
            failures += 1
        }

        vietkey_init(0)
        let secure = FakeClient(bundleID: "com.google.Chrome", caret: 0)
        let locked = InputKeyHandler(secure: { true })
        if type("viee", into: secure, handler: locked).contains(true) || !secure.inserts.isEmpty {
            print("FAIL Secure Input inserted \(secure.inserts)")
            failures += 1
        }

        vietkey_init(0)
        let other = FakeClient(bundleID: "com.apple.TextEdit", caret: 0)
        if type("viee", into: other, handler: handler).contains(true) || !other.inserts.isEmpty {
            print("FAIL TextEdit inserted \(other.inserts)")
            failures += 1
        }

        // A word begun in another app is not continued in the browser.
        let chrome = FakeClient(bundleID: "com.google.Chrome", caret: 3)
        if handler.handle(keycode: 14, character: "e".unicodeScalars.first!.value, flags: 0, client: chrome)
            || !chrome.inserts.isEmpty {
            print("FAIL a TextEdit word continued in Chrome: \(chrome.inserts)")
            failures += 1
        }
        return failures
    }

    // A field with no caret, or one before the word (a hidden textarea), ends the word instead.
    static func noCaretFailures() -> Int {
        var failures = 0
        vietkey_init(0)
        let handler = InputKeyHandler(secure: { false })
        let client = FakeClient(bundleID: "com.google.Chrome", caret: 0)
        _ = type("vie", into: client, handler: handler)
        client.caret = NSNotFound
        if handler.handle(keycode: 14, character: "e".unicodeScalars.first!.value, flags: 0, client: client)
            || !client.inserts.isEmpty {
            print("FAIL no caret inserted \(client.inserts)")
            failures += 1
        }

        vietkey_init(0)
        let hidden = FakeClient(bundleID: "com.google.Chrome", caret: 0)
        _ = handler.handle(keycode: 9, character: "v".unicodeScalars.first!.value, flags: 0, client: hidden)
        _ = handler.handle(keycode: 34, character: "i".unicodeScalars.first!.value, flags: 0, client: hidden)
        _ = handler.handle(keycode: 14, character: "e".unicodeScalars.first!.value, flags: 0, client: hidden)
        if handler.handle(keycode: 14, character: "e".unicodeScalars.first!.value, flags: 0, client: hidden)
            || !hidden.inserts.isEmpty {
            print("FAIL a caret before the word inserted \(hidden.inserts)")
            failures += 1
        }
        // The word ended: the next e starts a new one rather than replacing.
        hidden.caret = 4
        if handler.handle(keycode: 14, character: "e".unicodeScalars.first!.value, flags: 0, client: hidden) {
            print("FAIL the word did not end after the refused replacement")
            failures += 1
        }
        return failures
    }

    // AC-008: the input method reads the caret only, never the field's text.
    static func readsNoTextFailures() -> Int {
        let folder = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "macos/InputMethod")
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        let swift = files.filter { $0.pathExtension == "swift" }
        guard !swift.isEmpty else {
            print("FAIL no input method sources under \(folder.path)")
            return 1
        }
        let reads = ["attributedSubstring", "string(from", "characterIndex", ".length()", "firstRect", "attributedString", "markedRange", "setMarkedText"]
        var failures = 0
        for file in swift {
            let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
            for read in reads where text.contains(read) {
                print("FAIL \(file.lastPathComponent) calls \(read)")
                failures += 1
            }
        }
        return failures
    }

    // Google Docs keeps one letter in its input buffer (caret 1): a one-letter change is typed,
    // a longer one reaches the app as typed and ends the word, never duplicating text.
    static func oneLetterBufferFailures() -> Int {
        var failures = 0
        vietkey_init(0)
        let handler = InputKeyHandler(secure: { false })
        let docs = FakeClient(bundleID: "com.google.Chrome", caret: 1)
        for (keycode, ch) in [(UInt16(45), "n"), (4, "h"), (0, "a")] {
            _ = handler.handle(keycode: keycode, character: ch.unicodeScalars.first!.value, flags: 0, client: docs)
        }
        let consumed = handler.handle(keycode: 0, character: "a".unicodeScalars.first!.value, flags: 0, client: docs)
        if !consumed || !same(docs.inserts, [("â", NSRange(location: 0, length: 1))]) {
            print("FAIL Docs' one-letter change: consumed \(consumed), \(docs.inserts)")
            failures += 1
        }
        docs.inserts.removeAll()
        _ = handler.handle(keycode: 35, character: "p".unicodeScalars.first!.value, flags: 0, client: docs)
        if handler.handle(keycode: 38, character: "j".unicodeScalars.first!.value, flags: 0, client: docs)
            || !docs.inserts.isEmpty {
            print("FAIL Docs' two-letter change was typed: \(docs.inserts)")
            failures += 1
        }
        return failures
    }

    // A caret that moved by anything but the word's own keys (a click, a paste) ends the word,
    // so the next key never replaces letters at the new place; Backspace keeps it.
    static func caretMovedFailures() -> Int {
        var failures = 0
        let handler = InputKeyHandler(secure: { false })
        let s = "s".unicodeScalars.first!.value

        vietkey_init(0)
        let clicked = FakeClient(bundleID: "com.google.Chrome", caret: 10)
        _ = type("nha", into: clicked, handler: handler)
        clicked.caret = 50
        if handler.handle(keycode: 1, character: s, flags: 0, client: clicked) || !clicked.inserts.isEmpty {
            print("FAIL a click mid-word: the next key replaced \(clicked.inserts)")
            failures += 1
        }

        vietkey_init(0)
        let pasted = FakeClient(bundleID: "com.google.Chrome", caret: 0)
        _ = type("nha", into: pasted, handler: handler)
        let command: UInt64 = 0x100000
        if !handler.handle(keycode: 9, character: "v".unicodeScalars.first!.value, flags: command, client: pasted) {
            pasted.caret += 3
        }
        if handler.handle(keycode: 1, character: s, flags: 0, client: pasted) || !pasted.inserts.isEmpty {
            print("FAIL a paste mid-word: the next key replaced \(pasted.inserts)")
            failures += 1
        }

        vietkey_init(0)
        let erased = FakeClient(bundleID: "com.google.Chrome", caret: 0)
        _ = type("viet", into: erased, handler: handler)
        if !handler.handle(keycode: 51, character: 0x7f, flags: 0, client: erased) {
            erased.caret -= 1
        }
        _ = handler.handle(keycode: 14, character: "e".unicodeScalars.first!.value, flags: 0, client: erased)
        if !same(erased.inserts, [("ê", NSRange(location: 2, length: 1))]) {
            print("FAIL Backspace ended the word: \(erased.inserts)")
            failures += 1
        }
        return failures
    }

    // A click back to where the last key was typed is still a moved caret.
    static func clickToLastCaretFailures() -> Int {
        vietkey_init(0)
        let handler = InputKeyHandler(secure: { false })
        let client = FakeClient(bundleID: "com.google.Chrome", caret: 10)
        _ = type("nha", into: client, handler: handler)
        client.caret = 12
        if handler.handle(keycode: 1, character: "s".unicodeScalars.first!.value, flags: 0, client: client)
            || !client.inserts.isEmpty {
            print("FAIL a click between h and a: the next key replaced \(client.inserts)")
            return 1
        }
        return 0
    }

    // After Select All, Chrome keeps reporting the caret from before it until a key is typed, so
    // the word typed over the selection still transforms: `dd` and VNI `d9` make đ.
    static func selectAllFailures() -> Int {
        var failures = 0
        let command: UInt64 = 0x100000
        for (method, keys) in [(Int32(0), [(UInt16(2), "d"), (2, "d")]), (1, [(2, "d"), (25, "9")])] {
            vietkey_init(0)
            vietkey_set_input_method(method)
            let handler = InputKeyHandler(secure: { false })
            let client = FakeClient(bundleID: "com.google.Chrome", caret: 0)
            _ = type("vat", into: client, handler: handler)
            _ = handler.handle(keycode: 0, character: "a".unicodeScalars.first!.value, flags: command, client: client)
            // The selection (0, 3) is replaced by the first key; Chrome still says (3, 0).
            if !handler.handle(keycode: keys[0].0, character: keys[0].1.unicodeScalars.first!.value, flags: 0, client: client) {
                client.caret = 1
            }
            let consumed = handler.handle(keycode: keys[1].0, character: keys[1].1.unicodeScalars.first!.value,
                                          flags: 0, client: client)
            if !consumed || !same(client.inserts, [("đ", NSRange(location: 0, length: 1))]) {
                print("FAIL select all then \(keys.map { $0.1 }.joined()): consumed \(consumed), \(client.inserts)")
                failures += 1
            }
        }
        vietkey_set_input_method(0)
        return failures
    }

    static func same(_ a: [(String, NSRange)], _ b: [(String, NSRange)]) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy { $0.0 == $1.0 && NSEqualRanges($0.1, $1.1) }
    }

    // AC-021: beside an older Rustkey (whose tap types too) every key passes and the word ends.
    static func olderRustkeyFailures() -> Int {
        vietkey_init(0)
        var allowed = true
        let handler = InputKeyHandler(secure: { false }, allowed: { allowed })
        let client = FakeClient(bundleID: "com.google.Chrome", caret: 0)
        _ = type("vie", into: client, handler: handler)
        allowed = false
        let consumed = type("e", into: client, handler: handler)
        allowed = true
        let after = type("e", into: client, handler: handler)
        if consumed != [false] || after != [false] || !client.inserts.isEmpty {
            print("FAIL older Rustkey: consumed \(consumed), then \(after), inserts \(client.inserts)")
            return 1
        }
        return 0
    }

    /// A Mach-O header loading the system WebKit, standing for a Tauri app's executable.
    static func webKitExecutable() -> URL {
        let path = Array("/System/Library/Frameworks/WebKit.framework/Versions/A/WebKit".utf8) + [0, 0, 0, 0, 0, 0, 0, 0]
        let size = UInt32(24 + path.count)
        var data = Data()
        for word: UInt32 in [0xFEED_FACF, 0x0100_000C, 0, 2, 1, size, 0, 0, 0xC, size, 24, 0, 0, 0] {
            withUnsafeBytes(of: word.littleEndian) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: path)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("rustkey-controller-\(getpid())-tauri")
        try? data.write(to: url)
        return url
    }

    // 2026-12-13-m-webkit-app-typing AC-001: a Tauri app's marks come as one insert each.
    static func webKitAppFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let tauri = webKitExecutable()
        let handler = InputKeyHandler(secure: { false }, executable: { $0 == "dev.tammai.agentfactory" ? tauri : nil })
        let client = FakeClient(bundleID: "dev.tammai.agentfactory", caret: 0)
        let consumed = type("tieesng", into: client, handler: handler)
        let expected: [(String, NSRange)] = [("ê", NSRange(location: 2, length: 1)), ("ế", NSRange(location: 2, length: 1))]
        if consumed != [false, false, false, true, true, false, false] || !same(client.inserts, expected) {
            print("FAIL tieesng in a Tauri app: consumed \(consumed), inserts \(client.inserts)")
            failures += 1
        }
        let other = FakeClient(bundleID: "dev.example.native", caret: 0)
        if type("tieesng", into: other, handler: handler).contains(true) || !other.inserts.isEmpty {
            print("FAIL an app without WebKit went through the input method: \(other.inserts)")
            failures += 1
        }
        return failures
    }
}
