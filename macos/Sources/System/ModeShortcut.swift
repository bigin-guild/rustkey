import CoreGraphics

enum ModeShortcut {
    enum Action: Equatable {
        case passThrough
        case consume
        case toggle
    }

    // Option+Z: the global language switch (prd.md § 6.1).
    static func action(
        keycode: UInt16,
        flags: CGEventFlags,
        secure: Bool,
        autorepeat: Int64,
        enabled: Bool = true
    ) -> Action {
        guard enabled, matches(keycode: keycode, flags: flags), !secure else {
            return .passThrough
        }
        return toggles(autorepeat: autorepeat) ? .toggle : .consume
    }

    static func matches(keycode: UInt16, flags: CGEventFlags) -> Bool {
        keycode == 6
            && flags.contains(.maskAlternate)
            && !flags.contains(.maskShift)
            && !flags.contains(.maskControl)
            && !flags.contains(.maskCommand)
    }

    static func toggles(autorepeat: Int64) -> Bool {
        autorepeat == 0
    }
}

// A lone Globe (fn) tap: pressed and released quickly with nothing in between,
// so the fn chords (Home/End on the arrows, the F-keys, fn+click) never toggle.
struct GlobeShortcut {
    static let keycode: UInt16 = 63
    static let maxTapNanoseconds: UInt64 = 500_000_000
    private static let otherModifiers: CGEventFlags = [
        .maskShift, .maskControl, .maskAlternate, .maskCommand,
    ]

    private var down = false
    private var interrupted = false
    private var pressedAt: UInt64 = 0

    // True when this flags change completes a lone Globe tap that should toggle.
    mutating func flagsChanged(
        keycode: UInt16,
        flags: CGEventFlags,
        enabled: Bool,
        secure: Bool,
        timestamp: UInt64 = 0
    ) -> Bool {
        guard keycode == Self.keycode else {
            if down {
                interrupted = true
            }
            return false
        }
        if flags.contains(.maskSecondaryFn) {
            down = true
            pressedAt = timestamp
            // Secure Input hides the keys of a chord, so a hold that starts
            // under it can never be proven lone.
            interrupted = secure || !flags.isDisjoint(with: Self.otherModifiers)
            return false
        }
        let quick = timestamp >= pressedAt && timestamp - pressedAt <= Self.maxTapNanoseconds
        let completed = down && !interrupted && quick && flags.isDisjoint(with: Self.otherModifiers)
        reset()
        return completed && enabled && !secure
    }

    // Any other input (a key, a click, a media key) while Globe is held makes the hold a chord.
    mutating func keyDown() {
        if down {
            interrupted = true
        }
    }

    mutating func reset() {
        down = false
        interrupted = false
        pressedAt = 0
    }
}

// Beside GlobeShortcut, not in Input/, so the chord tests compile without a live tap.
enum EventTapInput {
    // 14 is NX_SYSDEFINED: brightness, volume and Touch Bar keys, which an fn
    // chord can send instead of a keyDown. CGEventType has no case for it.
    static let systemDefined = CGEventType(rawValue: 14)!

    static let globeInterruptingTypes: [CGEventType] = [
        systemDefined, .leftMouseDown, .rightMouseDown, .otherMouseDown,
    ]

    static let mask: CGEventMask = ([CGEventType.keyDown, .flagsChanged] + globeInterruptingTypes)
        .reduce(0) { $0 | (1 << $1.rawValue) }

    static func interruptsGlobe(_ type: CGEventType) -> Bool {
        globeInterruptingTypes.contains(type)
    }
}
