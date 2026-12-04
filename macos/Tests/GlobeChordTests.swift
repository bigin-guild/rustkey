import CoreGraphics
import Foundation

@main
struct GlobeChordTests {
    static let globe: UInt16 = 63
    static let fn: CGEventFlags = [.maskSecondaryFn]
    static let ms: UInt64 = 1_000_000

    static func main() {
        var failures = 0
        failures += otherInputFailures()
        failures += resetFailures()
        failures += longHoldFailures()
        failures += secureAtPressFailures()
        if failures > 0 {
            exit(1)
        }
        print("globe chord tests: all cases pass")
    }

    static func check(_ ok: Bool, _ message: String) -> Int {
        if ok {
            return 0
        }
        print("FAIL \(message)")
        return 1
    }

    static func press(_ s: inout GlobeShortcut, at time: UInt64 = 0, secure: Bool = false) -> Bool {
        s.flagsChanged(keycode: globe, flags: fn, enabled: true, secure: secure, timestamp: time)
    }

    static func release(_ s: inout GlobeShortcut, at time: UInt64 = 100 * 1_000_000, secure: Bool = false) -> Bool {
        s.flagsChanged(keycode: globe, flags: [], enabled: true, secure: secure, timestamp: time)
    }

    static func otherInputFailures() -> Int {
        var failures = 0
        // fn+brightness and fn+click arrive as system-defined and mouse events, not keyDown.
        for type in EventTapInput.globeInterruptingTypes {
            var s = GlobeShortcut()
            _ = press(&s)
            if EventTapInput.interruptsGlobe(type) {
                s.keyDown()
            }
            failures += check(!release(&s), "event type \(type.rawValue) during a Globe hold toggled")
        }
        let types = EventTapInput.globeInterruptingTypes.map(\.rawValue)
        failures += check(types.contains(14), "system-defined events (media and brightness keys) do not interrupt Globe")
        failures += check(types.contains(CGEventType.leftMouseDown.rawValue), "a click does not interrupt Globe")
        failures += check(types.contains(CGEventType.rightMouseDown.rawValue), "a right click does not interrupt Globe")
        failures += check(
            EventTapInput.mask & (1 << 14) != 0 && EventTapInput.mask & (1 << CGEventType.leftMouseDown.rawValue) != 0,
            "the tap mask does not receive system-defined or mouse events"
        )
        failures += check(
            EventTapInput.mask & (1 << CGEventType.keyDown.rawValue) != 0
                && EventTapInput.mask & (1 << CGEventType.flagsChanged.rawValue) != 0,
            "the tap mask lost keyDown or flagsChanged"
        )
        return failures
    }

    static func resetFailures() -> Int {
        var s = GlobeShortcut()
        _ = press(&s)
        s.reset()
        return check(!release(&s), "a release after a reset toggled")
    }

    static func longHoldFailures() -> Int {
        var failures = 0
        var long = GlobeShortcut()
        _ = press(&long, at: 0)
        failures += check(!release(&long, at: 3_000 * ms), "a 3 s fn hold toggled")
        var quick = GlobeShortcut()
        _ = press(&quick, at: 0)
        failures += check(release(&quick, at: 200 * ms), "a 200 ms tap did not toggle")
        return failures
    }

    static func secureAtPressFailures() -> Int {
        var s = GlobeShortcut()
        _ = press(&s, secure: true)
        return check(!release(&s, secure: false), "a press under Secure Input toggled after it ended")
    }
}
