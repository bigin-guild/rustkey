import Carbon
import Foundation

@main
struct KeyLayoutTests {
    static func main() {
        if !translatesThroughTheLayout() {
            exit(1)
        }
        print("key layout tests: all cases pass")
    }

    static func source(_ id: String) -> TISInputSource? {
        let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
        let list = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]
        return list?.first
    }

    static func translatesThroughTheLayout() -> Bool {
        var ok = true
        let cases: [(String, UInt16, Character)] = [
            ("com.apple.keylayout.French", 12, "a"),
            ("com.apple.keylayout.French", 0, "q"),
            ("com.apple.keylayout.Dvorak", 1, "o"),
            ("com.apple.keylayout.US", 0, "a"),
            ("com.apple.keylayout.US", 1, "s"),
        ]
        for (id, keycode, expected) in cases {
            guard let source = source(id) else {
                print("FAIL no input source \(id) on this Mac")
                ok = false
                continue
            }
            let layout = KeyLayout(source: source)
            let got = layout.character(for: keycode)
            if got != expected.unicodeScalars.first!.value {
                print("FAIL \(id) keycode \(keycode): \(got), want \(expected)")
                ok = false
            }
        }
        let empty = KeyLayout(source: nil)
        if empty.character(for: 0) != 0 {
            print("FAIL a layout without data must give 0")
            ok = false
        }
        return ok
    }
}
