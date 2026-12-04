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
        autorepeat: Int64
    ) -> Action {
        guard matches(keycode: keycode, flags: flags), !secure else {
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
