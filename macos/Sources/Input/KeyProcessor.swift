import Foundation

final class KeyProcessor {
    private let injector = TextInjector()
    var onEscape: ((String) -> Void)?

    /// True when the shell must swallow the original key; a REPLACE_AND_PASS injects but lets it through.
    func process(keycode: UInt16, flags: UInt64, secure: Bool, bundleID: String?, pid: pid_t) -> Bool {
        let result = vietkey_process_key(keycode, flags, secure ? 1 : 0)
        guard result.action != VIETKEY_PASS_THROUGH else {
            return false
        }
        let text = result.text.map { String(cString: $0) } ?? ""
        if Learning.shouldLearn(keycode: keycode, action: result.action), !text.isEmpty {
            onEscape?(text)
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
