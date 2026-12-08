import AppKit
import Carbon
import Foundation

@main
struct KeyProcessorTests {
    static func main() {
        var ok = keysPassThroughAnInputMethodAndEndTheWord()
        ok = aPanelWithTheKeysGetsTheText() && ok
        ok = withoutAnotherFocusedAppTheFrontmostGetsIt() && ok
        ok = escapeOffPassesTheKeyAndEndsTheWord() && ok
        ok = escapeOffKeepsTheSentenceCapital() && ok
        ok = browserKeysGoToTheInputMethod() && ok
        ok = anotherSourceChangesNothingOnceAdopted() && ok
        ok = beforeAdoptionTheTapTypesAsToday() && ok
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

    // With Escape restores off, Escape reaches the app and ends the word, and
    // nothing is rolled back or learned.
    static func escapeOffPassesTheKeyAndEndsTheWord() -> Bool {
        guard let abc = source("com.apple.keylayout.ABC") else {
            print("FAIL ABC missing on this Mac")
            return false
        }
        vietkey_init(0)
        let processor = KeyProcessor(
            inputMethod: CurrentInputMethod(currentSource: { abc }),
            keyFocus: KeyFocus(focusedPid: { nil })
        )
        vietkey_set_escape_restores(0)
        defer { vietkey_set_escape_restores(1) }
        var learned: String?
        processor.onEscape = { learned = $0 }
        var ok = true
        _ = press(9, "v")
        _ = press(34, "i")
        _ = press(14, "e")
        _ = press(14, "e")

        if processor.process(keycode: 53, flags: 0, secure: false, bundleID: nil, pid: 0) {
            print("FAIL Escape was swallowed with Escape restores off")
            ok = false
        }
        if let learned {
            print("FAIL Escape handed \(learned) to learn with Escape restores off")
            ok = false
        }
        let next = press(14, "e")
        let text = next.text.map { String(cString: $0) } ?? ""
        if text.contains("ê") || text.contains("vi") {
            print("FAIL the word before Escape carried over: \(text)")
            ok = false
        }
        return ok
    }

    // Escape with the switch on ends the word and keeps a pending sentence
    // capital; with it off it must do the same.
    static func escapeOffKeepsTheSentenceCapital() -> Bool {
        guard let abc = source("com.apple.keylayout.ABC") else {
            print("FAIL ABC missing on this Mac")
            return false
        }
        vietkey_init(0)
        vietkey_set_capitalize_sentences(1)
        defer { vietkey_set_capitalize_sentences(0) }
        let processor = KeyProcessor(
            inputMethod: CurrentInputMethod(currentSource: { abc }),
            keyFocus: KeyFocus(focusedPid: { nil })
        )
        vietkey_set_escape_restores(0)
        defer { vietkey_set_escape_restores(1) }
        _ = press(0, "a")
        _ = press(47, ".")
        _ = press(49, " ")
        _ = processor.process(keycode: 53, flags: 0, secure: false, bundleID: nil, pid: 0)
        let next = press(11, "b")
        let text = next.text.map { String(cString: $0) } ?? ""
        guard text == "B" else {
            print("FAIL Escape with the switch off cancelled the sentence capital: \(text)")
            return false
        }
        return true
    }

    static func freshDefaults() -> UserDefaults {
        let name = "dev.rustkey.processor-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    /// Whether the engine still holds `vie` from keys the processor saw: a second e makes ê.
    static func engineHoldsTheWord() -> Bool {
        let next = press(14, "e")
        return (next.text.map { String(cString: $0) } ?? "").contains("ê")
    }

    static func feed(_ processor: KeyProcessor, bundleID: String) {
        for keycode: UInt16 in [9, 34, 14] {
            _ = processor.process(keycode: keycode, flags: 0, secure: false, bundleID: bundleID, pid: 0)
        }
    }

    // AC-004: with Rustkey's source selected, the tap leaves a browser's keys to the
    // input method (its own process and engine) and keeps typing in other apps.
    static func browserKeysGoToTheInputMethod() -> Bool {
        guard let abc = source("com.apple.keylayout.ABC") else {
            print("FAIL ABC missing on this Mac")
            return false
        }
        let defaults = freshDefaults()
        // ABC stands in for Rustkey's source.
        let processor = KeyProcessor(
            inputMethod: CurrentInputMethod(currentSource: { abc }, isRustkey: { CFEqual($0, abc) }),
            keyFocus: KeyFocus(focusedPid: { nil }),
            sourceState: InputSourceState(defaults: defaults, enabled: { true })
        )
        var ok = true
        vietkey_init(0)
        feed(processor, bundleID: "com.google.Chrome")
        if engineHoldsTheWord() {
            print("FAIL the tap's engine took Chrome's keys while Rustkey's source is selected")
            ok = false
        }
        vietkey_init(0)
        feed(processor, bundleID: "com.apple.TextEdit")
        if !engineHoldsTheWord() {
            print("FAIL the tap stopped typing in TextEdit while Rustkey's source is selected")
            ok = false
        }
        if !defaults.bool(forKey: "rustkey.inputSourceAdopted") {
            print("FAIL selecting Rustkey's source did not record it as taken up")
            ok = false
        }
        return ok
    }

    // AC-014: once taken up, Rustkey's source is the switch: ABC means Rustkey is off.
    static func anotherSourceChangesNothingOnceAdopted() -> Bool {
        guard let abc = source("com.apple.keylayout.ABC") else {
            print("FAIL ABC missing on this Mac")
            return false
        }
        let defaults = freshDefaults()
        defaults.set(true, forKey: "rustkey.inputSourceAdopted")
        let processor = KeyProcessor(
            inputMethod: CurrentInputMethod(currentSource: { abc }, isRustkey: { _ in false }),
            keyFocus: KeyFocus(focusedPid: { nil }),
            sourceState: InputSourceState(defaults: defaults, enabled: { true })
        )
        var ok = true
        for app in ["com.apple.TextEdit", "com.google.Chrome"] {
            vietkey_init(0)
            feed(processor, bundleID: app)
            if engineHoldsTheWord() {
                print("FAIL ABC selected: the tap typed in \(app)")
                ok = false
            }
        }
        // Removed from the input menu, the source no longer switches Rustkey off.
        let removed = KeyProcessor(
            inputMethod: CurrentInputMethod(currentSource: { abc }, isRustkey: { _ in false }),
            keyFocus: KeyFocus(focusedPid: { nil }),
            sourceState: InputSourceState(defaults: defaults, enabled: { false })
        )
        vietkey_init(0)
        feed(removed, bundleID: "com.apple.TextEdit")
        if !engineHoldsTheWord() {
            print("FAIL with Rustkey's source removed, the tap stopped typing")
            ok = false
        }
        return ok
    }

    // AC-015: until the user picks Rustkey's source once, everything types as today.
    static func beforeAdoptionTheTapTypesAsToday() -> Bool {
        guard let abc = source("com.apple.keylayout.ABC") else {
            print("FAIL ABC missing on this Mac")
            return false
        }
        let processor = KeyProcessor(
            inputMethod: CurrentInputMethod(currentSource: { abc }, isRustkey: { _ in false }),
            keyFocus: KeyFocus(focusedPid: { nil }),
            sourceState: InputSourceState(defaults: freshDefaults(), enabled: { true })
        )
        var ok = true
        for app in ["com.apple.TextEdit", "com.google.Chrome"] {
            vietkey_init(0)
            feed(processor, bundleID: app)
            if !engineHoldsTheWord() {
                print("FAIL before adoption the tap did not type in \(app)")
                ok = false
            }
        }
        return ok
    }
}
