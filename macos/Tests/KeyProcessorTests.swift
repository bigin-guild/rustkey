import AppKit
import Carbon
import Foundation

@main
struct KeyProcessorTests {
    static func main() {
        var ok = keysPassThroughAnInputMethodAndEndTheWord()
        ok = aPanelWithTheKeysGetsTheText() && ok
        ok = withoutAnotherFocusedAppTheFrontmostGetsIt() && ok
        if !ok {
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

    // Spotlight's panel has the keys while the app behind it stays frontmost;
    // the Dock stands in for it, as a running process with a bundle ID.
    static func aPanelWithTheKeysGetsTheText() -> Bool {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            print("FAIL the Dock is not running")
            return false
        }
        let focus = KeyFocus(focusedPid: { dock.processIdentifier })
        let target = focus.target(frontmostBundleID: "com.apple.TextEdit", frontmostPid: 999_999)
        guard target.pid == dock.processIdentifier, target.bundleID == "com.apple.dock" else {
            print("FAIL the text went to \(target) instead of the app with the keys")
            return false
        }
        return true
    }

    static func withoutAnotherFocusedAppTheFrontmostGetsIt() -> Bool {
        var ok = true
        for focused: pid_t? in [nil, 0, -1, 4242] {
            let target = KeyFocus(focusedPid: { focused })
                .target(frontmostBundleID: "com.google.Chrome", frontmostPid: 4242)
            if target.pid != 4242 || target.bundleID != "com.google.Chrome" {
                print("FAIL focused \(String(describing: focused)) moved the text to \(target)")
                ok = false
            }
        }
        return ok
    }
}
