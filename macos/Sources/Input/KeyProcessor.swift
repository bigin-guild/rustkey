import Foundation

final class KeyProcessor {
    private let injector = TextInjector()

    /// True when the shell must swallow the original key and inject the result.
    func process(keycode: UInt16, flags: UInt64, secure: Bool) -> Bool {
        let result = vietkey_process_key(keycode, flags, secure ? 1 : 0)
        guard result.action == VIETKEY_REPLACE else {
            return false
        }
        let text = result.text.map { String(cString: $0) } ?? ""
        if !injector.replace(backspaces: Int(result.backspaces), text: text) {
            // The field did not receive the word; end it so the next key is not
            // computed against a display that never happened.
            vietkey_reset()
        }
        return true
    }

    func reset() {
        vietkey_reset()
    }
}
