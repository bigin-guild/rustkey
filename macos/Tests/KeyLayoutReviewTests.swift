import Carbon
import Foundation

@main
struct KeyLayoutReviewTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func main() {
        shiftedCharactersComeFromTheShiftTable()
        untranslatableKeysAreNotZero()
        theCurrentLayoutIsReadOnEveryKey()
        theRealLayoutIsStableBetweenKeys()
        capsLockHasItsOwnTable()
        aKeyLookupStaysWithinTheBudget()
        if failures > 0 {
            exit(1)
        }
        print("key layout review tests: all cases pass")
    }

    static func source(_ id: String) -> TISInputSource? {
        let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
        let list = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]
        return list?.first
    }

    static func scalar(_ text: String) -> UInt32 {
        text.unicodeScalars.first!.value
    }

    static func shiftedCharactersComeFromTheShiftTable() {
        guard let french = source("com.apple.keylayout.French"), let us = source("com.apple.keylayout.US") else {
            expect(false, "the French or US layout is missing")
            return
        }
        let azerty = KeyLayout(source: french)
        expect(azerty.character(for: 19) == scalar("é"), "AZERTY keycode 19 plain: \(azerty.character(for: 19))")
        expect(azerty.character(for: 19, shift: true) == scalar("2"), "AZERTY keycode 19 shifted: \(azerty.character(for: 19, shift: true))")
        let qwerty = KeyLayout(source: us)
        expect(qwerty.character(for: 18, shift: true) == scalar("!"), "US keycode 18 shifted: \(qwerty.character(for: 18, shift: true))")
        expect(qwerty.character(for: 0, shift: true) == scalar("A"), "US keycode 0 shifted: \(qwerty.character(for: 0, shift: true))")
    }

    // 0 means "no layout"; a key a real layout can't give as one character
    // must not fall back to its US letter.
    static func untranslatableKeysAreNotZero() {
        guard let us = source("com.apple.keylayout.US") else {
            return
        }
        let layout = KeyLayout(source: us)
        for keycode in UInt16(0)..<128 {
            expect(layout.character(for: keycode) != 0, "US keycode \(keycode) gives 0 on a real layout")
        }
    }

    static func theCurrentLayoutIsReadOnEveryKey() {
        guard let french = source("com.apple.keylayout.French"), let us = source("com.apple.keylayout.US") else {
            return
        }
        var active = us
        let current = CurrentKeyLayout(currentSource: { active }, keyboardType: { 40 })
        let before = current.key(12, shift: false)
        expect(before.character == scalar("q"), "US keycode 12")
        expect(!before.changed, "no switch reported a change")
        active = french
        let after = current.key(12, shift: false)
        expect(after.changed, "a switch was not noticed")
        expect(after.character == scalar("a"), "after switching to AZERTY, keycode 12")
        expect(!current.key(12, shift: false).changed, "one switch reported twice")
    }

    // If the system handed back a value that compares unequal each time,
    // every key would drop the word.
    static func theRealLayoutIsStableBetweenKeys() {
        let current = CurrentKeyLayout()
        _ = current.key(0, shift: false)
        for _ in 0..<1_000 {
            if current.key(0, shift: false).changed {
                expect(false, "the unchanged system layout reads as a switch")
                return
            }
        }
    }

    static func capsLockHasItsOwnTable() {
        guard let us = source("com.apple.keylayout.US") else {
            return
        }
        let layout = KeyLayout(source: us)
        expect(layout.character(for: 0, shift: false, capsLock: true) == scalar("A"), "US Caps Lock keycode 0: \(layout.character(for: 0, shift: false, capsLock: true))")
        expect(layout.character(for: 18, shift: false, capsLock: true) == scalar("1"), "US Caps Lock keycode 18: \(layout.character(for: 18, shift: false, capsLock: true))")
    }

    static func aKeyLookupStaysWithinTheBudget() {
        let current = CurrentKeyLayout()
        let count = 20_000
        let start = Date()
        for index in 0..<count {
            _ = current.key(UInt16(index % 50), shift: index % 3 == 0, capsLock: false)
        }
        let perKeyMs = Date().timeIntervalSince(start) * 1000 / Double(count)
        expect(perKeyMs < 0.1, "layout lookup: \(perKeyMs) ms per key")
    }
}
