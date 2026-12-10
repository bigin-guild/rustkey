import AppKit
import Carbon
import Foundation

@main
struct KeyProcessorTests {
    static func main() {
        var ok = keysPassThroughAnInputMethodAndEndTheWord()
        ok = aPanelWithTheKeysGetsTheText() && ok
        ok = withoutAnotherFocusedAppTheFrontmostGetsIt() && ok
        ok = aBusySpotlightKeepsTheKeys() && ok
        ok = aBusyLookupAfterAnAppSwitchTypesInTheFrontmostApp() && ok
        ok = anOpenPanelOfTheFrontmostAppGetsTheText() && ok
        ok = aPanelBehindTheFrontmostAnswerGetsTheText() && ok
        ok = anotherAppWithTheKeysAsksNoPanel() && ok
        ok = aKnownPanelOfTheFrontmostAppIsCheckedOnce() && ok
        ok = withNoPanelOfTheFrontmostAppNoPanelIsAsked() && ok
        ok = aPanelClosedUnnoticedGetsNoText() && ok
        ok = aBusyPanelNotificationKeepsWhatWasKnown() && ok
        ok = aPanelBusyWhileTypingKeepsTheText() && ok
        ok = aPanelAfterSpotlightGetsTheText() && ok
        ok = escapeOffPassesTheKeyAndEndsTheWord() && ok
        ok = escapeInSpotlightClosesItAndTeachesNothing() && ok
        ok = escapeClosesSpotlightAndPanels() && ok
        ok = escapeOffKeepsTheSentenceCapital() && ok
        ok = browserKeysGoToTheInputMethod() && ok
        ok = anotherSourceTypesAsBefore() && ok
        ok = oneSourceReadPerKey() && ok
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
        let focus = KeyFocus(lookup: { .app(dock.processIdentifier) })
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
            let target = KeyFocus(lookup: { focused.map { .app($0) } ?? .none })
                .target(frontmostBundleID: "com.google.Chrome", frontmostPid: 4242)
            if target.pid != 4242 || target.bundleID != "com.google.Chrome" {
                print("FAIL focused \(String(describing: focused)) moved the text to \(target)")
                ok = false
            }
        }
        return ok
    }

    // Spotlight busy searching fails the lookup for a moment; its panel still has the keys.
    static func aBusySpotlightKeepsTheKeys() -> Bool {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            print("FAIL the Dock is not running")
            return false
        }
        var answer = KeyFocus.Lookup.app(dock.processIdentifier)
        let focus = KeyFocus(lookup: { answer }, openPanel: { _ in nil })
        _ = focus.target(frontmostBundleID: "com.apple.TextEdit", frontmostPid: 999_999)
        answer = .busy
        let target = focus.target(frontmostBundleID: "com.apple.TextEdit", frontmostPid: 999_999)
        guard target.pid == dock.processIdentifier else {
            print("FAIL busy Spotlight lost the keys to \(target)")
            return false
        }
        return true
    }

    // A word must not land in the app used before, which last answered.
    static func aBusyLookupAfterAnAppSwitchTypesInTheFrontmostApp() -> Bool {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            print("FAIL the Dock is not running")
            return false
        }
        var answer = KeyFocus.Lookup.app(dock.processIdentifier)
        let focus = KeyFocus(lookup: { answer }, openPanel: { _ in nil })
        _ = focus.target(frontmostBundleID: "com.apple.dock", frontmostPid: dock.processIdentifier)
        answer = .busy
        let target = focus.target(frontmostBundleID: "com.google.antigravity", frontmostPid: 4242)
        guard target.pid == 4242, target.bundleID == "com.google.antigravity" else {
            print("FAIL after an app switch the text went to \(target), the app used before")
            return false
        }
        return true
    }

    // An open or save panel runs in its own process; the frontmost app it belongs to
    // never sees keys posted to it, and beeps. The Dock stands in for the panel's process.
    static func anOpenPanelOfTheFrontmostAppGetsTheText() -> Bool {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            print("FAIL the Dock is not running")
            return false
        }
        var asked: [pid_t] = []
        let focus = KeyFocus(lookup: { .busy }, openPanel: { frontmost in
            asked.append(frontmost)
            return dock.processIdentifier
        })
        let target = focus.target(frontmostBundleID: "com.google.antigravity", frontmostPid: 4242)
        guard target.pid == dock.processIdentifier, asked == [4242] else {
            print("FAIL the panel's text went to \(target); panels asked for \(asked)")
            return false
        }
        return true
    }

    // Seen from the tap, the system-wide lookup names the frontmost app while its
    // open or save panel has the keys.
    static func aPanelBehindTheFrontmostAnswerGetsTheText() -> Bool {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            print("FAIL the Dock is not running")
            return false
        }
        let focus = KeyFocus(lookup: { .app(4242) }, openPanel: { _ in dock.processIdentifier })
        let target = focus.target(frontmostBundleID: "com.google.antigravity", frontmostPid: 4242)
        guard target.pid == dock.processIdentifier else {
            print("FAIL the panel's text went to \(target)")
            return false
        }
        return true
    }

    // A panel's notification says whose field it holds; typing there asks that panel
    // once more, so a missed close can't send the word into a closed panel.
    static func aKnownPanelOfTheFrontmostAppIsCheckedOnce() -> Bool {
        var asked: [pid_t] = []
        let panels = OpenPanels(focusedOwner: { panel in
            asked.append(panel)
            return .app(4242)
        })
        panels.refresh(panel: 700)
        asked = []
        let panel = panels.panel(for: 4242)
        guard panel == 700, asked == [700] else {
            print("FAIL the frontmost app's panel gave \(String(describing: panel)) after asking \(asked)")
            return false
        }
        return true
    }

    // The point of keeping what the notifications said: an ordinary replacement asks no process.
    static func withNoPanelOfTheFrontmostAppNoPanelIsAsked() -> Bool {
        var asked = 0
        let panels = OpenPanels(focusedOwner: { _ in
            asked += 1
            return .app(4242)
        })
        panels.refresh(panel: 700)
        asked = 0
        let panel = panels.panel(for: 5151)
        guard panel == nil, asked == 0 else {
            print("FAIL another app's replacement gave \(String(describing: panel)) after asking \(asked) panels")
            return false
        }
        return true
    }

    static func aPanelClosedUnnoticedGetsNoText() -> Bool {
        var answer = KeyFocus.Lookup.app(4242)
        let panels = OpenPanels(focusedOwner: { _ in answer })
        panels.refresh(panel: 700)
        answer = .none
        let first = panels.panel(for: 4242)
        answer = .app(4242)
        let second = panels.panel(for: 4242)
        guard first == nil, second == nil else {
            print("FAIL a closed panel got the text: \(String(describing: first)), then \(String(describing: second))")
            return false
        }
        return true
    }

    // Opening and closing, a panel can fail a lookup between notifications; the
    // last one it answers decides.
    static func aBusyPanelNotificationKeepsWhatWasKnown() -> Bool {
        var answer = KeyFocus.Lookup.app(4242)
        let panels = OpenPanels(focusedOwner: { _ in answer })
        panels.refresh(panel: 700)
        answer = .busy
        panels.refresh(panel: 700)
        answer = .app(4242)
        guard panels.panel(for: 4242) == 700 else {
            print("FAIL a busy notification forgot the panel")
            return false
        }
        return true
    }

    // An open panel fails a lookup now and then while it's typed in (four in a row,
    // 50 ms each, measured); the app behind it beeps at a word sent there.
    static func aPanelBusyWhileTypingKeepsTheText() -> Bool {
        var answer = KeyFocus.Lookup.app(4242)
        let panels = OpenPanels(focusedOwner: { _ in answer })
        panels.refresh(panel: 700)
        answer = .busy
        let first = panels.panel(for: 4242)
        let second = panels.panel(for: 4242)
        guard first == 700, second == 700 else {
            print("FAIL a busy panel lost the text: \(String(describing: first)), then \(String(describing: second))")
            return false
        }
        return true
    }

    // TextEdit's open panel fails the system-wide lookup; Spotlight, used over TextEdit
    // before, last answered it, but the panel the notifications know has the keys now.
    static func aPanelAfterSpotlightGetsTheText() -> Bool {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            print("FAIL the Dock is not running")
            return false
        }
        var answer = KeyFocus.Lookup.app(dock.processIdentifier)
        var panelOpen = false
        let focus = KeyFocus(lookup: { answer }, openPanel: { _ in panelOpen ? 700 : nil })
        _ = focus.target(frontmostBundleID: "com.apple.TextEdit", frontmostPid: 4242)
        answer = .busy
        panelOpen = true
        let target = focus.target(frontmostBundleID: "com.apple.TextEdit", frontmostPid: 4242)
        guard target.pid == 700 else {
            print("FAIL the panel's text went to \(target), which last answered")
            return false
        }
        return true
    }

    // Spotlight answers the lookup itself; no panel is asked.
    static func anotherAppWithTheKeysAsksNoPanel() -> Bool {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            print("FAIL the Dock is not running")
            return false
        }
        var asked = 0
        let focus = KeyFocus(lookup: { .app(dock.processIdentifier) }, openPanel: { _ in
            asked += 1
            return 1
        })
        let target = focus.target(frontmostBundleID: "com.apple.TextEdit", frontmostPid: 4242)
        guard target.pid == dock.processIdentifier, asked == 0 else {
            print("FAIL Spotlight's text went to \(target) after asking \(asked) panels")
            return false
        }
        return true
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
            keyFocus: KeyFocus(lookup: { .none })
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

    // Escape closes Spotlight: it must reach Spotlight, and neither give back the
    // keys nor teach the word.
    static func escapeInSpotlightClosesItAndTeachesNothing() -> Bool {
        guard let abc = source("com.apple.keylayout.ABC") else {
            print("FAIL ABC missing on this Mac")
            return false
        }
        vietkey_init(0)
        let processor = KeyProcessor(
            inputMethod: CurrentInputMethod(currentSource: { abc }),
            keyFocus: KeyFocus(lookup: { .none }, openPanel: { _ in nil })
        )
        var learned: String?
        processor.onEscape = { learned = $0 }
        var ok = true
        _ = press(9, "v")
        _ = press(34, "i")
        _ = press(14, "e")
        _ = press(14, "e")

        if processor.process(keycode: 53, flags: 0, secure: false, bundleID: "com.apple.campo", pid: 0) {
            print("FAIL Escape was swallowed in Spotlight")
            ok = false
        }
        if let learned {
            print("FAIL Escape in Spotlight handed \(learned) to learn")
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

    static func escapeClosesSpotlightAndPanels() -> Bool {
        var ok = true
        for id in ["com.apple.campo", "com.apple.Spotlight", "com.apple.appkit.xpc.openAndSavePanelService"]
            where !KeyFocus.escapeCloses(id) {
            print("FAIL Escape in \(id) would give back the keys")
            ok = false
        }
        for id: String? in [nil, "com.apple.TextEdit", "com.google.Chrome"] where KeyFocus.escapeCloses(id) {
            print("FAIL Escape in \(String(describing: id)) would not give back the keys")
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
            keyFocus: KeyFocus(lookup: { .none })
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
        // ABC stands in for Rustkey's source.
        let processor = KeyProcessor(
            inputMethod: CurrentInputMethod(currentSource: { abc }, isRustkey: { CFEqual($0, abc) }),
            keyFocus: KeyFocus(lookup: { .none })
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
        return ok
    }

    // With another source selected (ABC), the tap types in every app as in 0.4.7, Chrome included.
    static func anotherSourceTypesAsBefore() -> Bool {
        guard let abc = source("com.apple.keylayout.ABC") else {
            print("FAIL ABC missing on this Mac")
            return false
        }
        let processor = KeyProcessor(
            inputMethod: CurrentInputMethod(currentSource: { abc }, isRustkey: { _ in false }),
            keyFocus: KeyFocus(lookup: { .none })
        )
        var ok = true
        for app in ["com.apple.TextEdit", "com.google.Chrome"] {
            vietkey_init(0)
            feed(processor, bundleID: app)
            if !engineHoldsTheWord() {
                print("FAIL ABC selected: the tap did not type in \(app)")
                ok = false
            }
        }
        return ok
    }

    // The key path asks macOS for the current source once per key (Constitution §IV).
    static func oneSourceReadPerKey() -> Bool {
        guard let abc = source("com.apple.keylayout.ABC") else {
            print("FAIL ABC missing on this Mac")
            return false
        }
        var reads = 0
        let processor = KeyProcessor(
            inputMethod: CurrentInputMethod(currentSource: { reads += 1; return abc }, isRustkey: { _ in false }),
            keyFocus: KeyFocus(lookup: { .none })
        )
        vietkey_init(0)
        _ = processor.process(keycode: 9, flags: 0, secure: false, bundleID: "com.google.Chrome", pid: 0)
        if reads != 1 {
            print("FAIL one key read the current source \(reads) times")
            return false
        }
        return true
    }
}
