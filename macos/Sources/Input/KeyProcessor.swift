import CoreGraphics
import Foundation

final class KeyProcessor {
    private let injector = TextInjector()
    private let layout = CurrentKeyLayout()
    private let inputMethod: CurrentInputMethod
    var onEscape: ((String) -> Void)?

    init(inputMethod: CurrentInputMethod = CurrentInputMethod()) {
        self.inputMethod = inputMethod
    }

    /// True when the shell must swallow the original key; a REPLACE_AND_PASS injects but lets it through.
    func process(keycode: UInt16, flags: UInt64, secure: Bool, bundleID: String?, pid: pid_t) -> Bool {
        if inputMethod.passesThrough() {
            // The input method composes from these keys; a word begun before it is over.
            vietkey_reset()
            return false
        }
        if layout.changed() {
            // A word begun on another layout is not this one's letters.
            vietkey_reset()
        }
        // The app receives the character for the held Shift and Caps Lock, so a
        // word end is judged by it; the engine takes a letter's case from the flags.
        let ch = layout.character(
            for: keycode,
            shift: flags & CGEventFlags.maskShift.rawValue != 0,
            capsLock: flags & CGEventFlags.maskAlphaShift.rawValue != 0
        )
        let result = vietkey_process_char(keycode, ch, flags, secure ? 1 : 0)
        guard result.action != VIETKEY_PASS_THROUGH else {
            return false
        }
        let text = result.text.map { String(cString: $0) } ?? ""
        if Learning.shouldLearn(keycode: keycode, action: result.action),
           let keys = vietkey_escaped_keys().map({ String(cString: $0) }), !keys.isEmpty {
            onEscape?(keys)
        }
        let strategy = InjectionStrategy.forBundleID(bundleID)
        if !injector.replace(
            backspaces: Int(result.backspaces),
            text: text,
            strategy: strategy,
            pid: pid
        ) {
            // The field did not receive the word; end it so the next key is not
            // computed against a display that never happened, and let the key
            // through rather than losing it.
            vietkey_reset()
            return false
        }
        // A restored word replaces the rendering, but the user's own ending key
        // still has to reach the app.
        return result.action == VIETKEY_REPLACE
    }

    func reset() {
        vietkey_reset()
    }
}
