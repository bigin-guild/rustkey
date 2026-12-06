import CoreGraphics
import Foundation

// A click can move the focus to another field, so the word being typed must end
// there: otherwise the next key that changes the word retypes it, old letters
// included, into the new field (`…@x.vn`, click, `tiee` → `vntiê`).
@main
struct ClickEndsWordTests {
    static func main() {
        var failures = 0
        failures += clickEndsTheWordFailures()
        if failures > 0 {
            exit(1)
        }
        print("click ends word tests: all cases pass")
    }

    static func check(_ ok: Bool, _ message: String) -> Int {
        if ok {
            return 0
        }
        print("FAIL \(message)")
        return 1
    }

    static func clickEndsTheWordFailures() -> Int {
        var failures = 0
        for type in [CGEventType.leftMouseDown, .rightMouseDown, .otherMouseDown] {
            failures += check(EventTapInput.endsWord(type), "a mouse down (type \(type.rawValue)) keeps the word")
            failures += check(
                EventTapInput.mask & (1 << type.rawValue) != 0,
                "the tap mask does not receive mouse down type \(type.rawValue)"
            )
        }
        // Brightness, volume and Touch Bar keys don't move the focus.
        failures += check(!EventTapInput.endsWord(EventTapInput.systemDefined), "a media key ends the word")
        failures += check(!EventTapInput.endsWord(.flagsChanged), "a modifier ends the word")
        return failures
    }
}
