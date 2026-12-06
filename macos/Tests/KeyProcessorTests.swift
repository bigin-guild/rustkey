import Carbon
import Foundation

@main
struct KeyProcessorTests {
    static func main() {
        if !keysPassThroughAnInputMethodAndEndTheWord() {
            exit(1)
        }
        print("key processor tests: all cases pass")
    }

    static func source(_ id: String) -> TISInputSource? {
        let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
        let list = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]
        return list?.first
    }

    static func press(_ keycode: UInt16, _ ch: Character) -> vietkey_result {
        vietkey_process_char(keycode, ch.unicodeScalars.first!.value, 0, 0)
    }

    // Keys before and after the input method go straight to the engine, so the
    // test injects nothing into the frontmost app.
    static func keysPassThroughAnInputMethodAndEndTheWord() -> Bool {
        guard let pinyin = source("com.apple.inputmethod.SCIM.ITABC"), let abc = source("com.apple.keylayout.ABC") else {
            print("FAIL Pinyin or ABC missing on this Mac")
            return false
        }
        vietkey_init(0)
        var active = abc
        let processor = KeyProcessor(inputMethod: CurrentInputMethod(currentSource: { active }))
        var ok = true
        _ = press(9, "v")
        _ = press(34, "i")
        _ = press(14, "e")

        active = pinyin
        if processor.process(keycode: 14, flags: 0, secure: false, bundleID: nil, pid: 0) {
            print("FAIL a key was swallowed while Pinyin is active")
            ok = false
        }

        active = abc
        let next = press(14, "e")
        let text = next.text.map { String(cString: $0) } ?? ""
        if text.contains("ê") {
            print("FAIL the word begun before Pinyin carried over: \(text)")
            ok = false
        }
        let resumed = press(14, "e")
        let typed = resumed.text.map { String(cString: $0) } ?? ""
        if !typed.contains("ê") {
            print("FAIL Vietnamese did not resume after ABC: \(typed)")
            ok = false
        }
        return ok
    }
}
