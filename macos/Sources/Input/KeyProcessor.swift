import Foundation

final class KeyProcessor {
    private let injector = TextInjector()

    /// True when the shell must swallow the original key and inject the result.
    func process(keycode: UInt16, flags: UInt64, secure: Bool, bundleID: String?, pid: pid_t) -> Bool {
        let result = vietkey_process_key(keycode, flags, secure ? 1 : 0)
        guard result.action == VIETKEY_REPLACE else {
            return false
        }
        let text = result.text.map { String(cString: $0) } ?? ""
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
        return true
    }

    func reset() {
        vietkey_reset()
    }
}
