import Carbon
import Foundation

@main
struct KeyLayoutTests {
    static func main() {
        let results = [
            translatesThroughTheLayout(),
            classifiesInputSources(),
            readsInputSourcesFromTheSystem(),
            switchingInputSourcesIsNoticed(),
            inputMethodCheckStaysWithinTheBudget(),
        ]
        if results.contains(false) {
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

    static func classifiesInputSources() -> Bool {
        let mode = kTISTypeKeyboardInputMode as String
        let method = kTISTypeKeyboardInputMethodModeEnabled as String
        let layout = kTISTypeKeyboardLayout as String
        let cases: [(String, [String], Bool)] = [
            (mode, ["zh-Hans"], true),
            (mode, ["zh-Hant"], true),
            (mode, ["yue-Hant"], true),
            (mode, ["ja"], true),
            (method, ["ja", "en"], true),
            (mode, ["ko"], true),
            (layout, ["en"], false),
            (layout, ["fr"], false),
            (layout, ["ko"], false),
            (mode, ["vi"], false),
            (mode, ["en"], false),
            (mode, ["hi"], false),
            (mode, ["zh_CN"], true),
            (mode, [], false),
        ]
        var ok = true
        for (type, languages, expected) in cases where InputMethodPassThrough.applies(type: type, languages: languages) != expected {
            print("FAIL \(type) \(languages): want \(expected)")
            ok = false
        }
        return ok
    }

    static func readsInputSourcesFromTheSystem() -> Bool {
        let cases: [(String, Bool)] = [
            ("com.apple.inputmethod.SCIM.ITABC", true),
            ("com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese", true),
            ("com.apple.inputmethod.Korean.2SetKorean", true),
            ("com.apple.inputmethod.Kotoeri.RomajiTyping.Roman", false),
            ("com.apple.keylayout.ABC", false),
        ]
        var ok = true
        for (id, expected) in cases {
            guard let source = source(id) else {
                print("FAIL no input source \(id) on this Mac")
                ok = false
                continue
            }
            if InputMethodPassThrough.applies(to: source) != expected {
                print("FAIL \(id): want \(expected)")
                ok = false
            }
            if expected && (InputMethodPassThrough.name(of: source) ?? "").isEmpty {
                print("FAIL \(id) has no name")
                ok = false
            }
        }
        return ok
    }

    static func switchingInputSourcesIsNoticed() -> Bool {
        guard let pinyin = source("com.apple.inputmethod.SCIM.ITABC"), let abc = source("com.apple.keylayout.ABC") else {
            print("FAIL Pinyin or ABC missing on this Mac")
            return false
        }
        var active = abc
        let current = CurrentInputMethod(currentSource: { active })
        var ok = true
        if current.current().passesThrough || current.passThroughName() != nil {
            print("FAIL ABC passes keys through")
            ok = false
        }
        active = pinyin
        if !current.current().passesThrough || (current.passThroughName() ?? "").isEmpty {
            print("FAIL a switch to Pinyin was not noticed")
            ok = false
        }
        active = abc
        if current.current().passesThrough {
            print("FAIL a switch back to ABC was not noticed")
            ok = false
        }
        return ok
    }

    static func inputMethodCheckStaysWithinTheBudget() -> Bool {
        let current = CurrentInputMethod()
        let count = 20_000
        let start = Date()
        for _ in 0..<count {
            _ = current.current().passesThrough
        }
        let perKeyMs = Date().timeIntervalSince(start) * 1000 / Double(count)
        if perKeyMs >= 0.1 {
            print("FAIL input method check: \(perKeyMs) ms per key")
            return false
        }
        return true
    }
}
