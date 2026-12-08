import Carbon
import Foundation

/// The part of an input method client the handler uses: the caret and one insert, never the text.
protocol TextClient: AnyObject {
    /// The app Rustkey's tap routes keys by.
    var bundleID: String? { get }
    func selectedRange() -> NSRange
    func insert(_ text: String, replacing range: NSRange)
}

/// Turns keys in Chromium browsers into one `insertText` per replacement.
final class InputKeyHandler {
    private let secure: () -> Bool
    private let allowed: () -> Bool
    var onEscape: ((String) -> Void)?

    init(secure: @escaping () -> Bool = { IsSecureEventInputEnabled() }, allowed: @escaping () -> Bool = { true }) {
        self.secure = secure
        self.allowed = allowed
    }

    /// True when the key is consumed; false lets it reach the app as typed.
    func handle(keycode: UInt16, character: UInt32, flags: UInt64, client: TextClient) -> Bool {
        guard allowed(), InputRoute.isBrowser(client.bundleID) else {
            // Rustkey's tap types in every other app, and an older Rustkey's tap types here too;
            // a word held here would be stale.
            vietkey_reset()
            return false
        }
        let result = vietkey_process_char(keycode, character, flags, secure() ? 1 : 0)
        guard result.action != VIETKEY_PASS_THROUGH else {
            return false
        }
        let text = result.text.map { String(cString: $0) } ?? ""
        if Learning.shouldLearn(keycode: keycode, action: result.action),
           let keys = vietkey_escaped_keys().map({ String(cString: $0) }), !keys.isEmpty {
            onEscape?(keys)
        }
        let backspaces = Int(result.backspaces)
        let kept = min(Int(result.kept), backspaces)
        // The replaced letters are the engine's own rendering of ASCII keys: all BMP and
        // precomposed, so their count in scalars is their length in UTF-16.
        let span = backspaces - kept
        let tail = String(String.UnicodeScalarView(text.unicodeScalars.dropFirst(kept)))
        // The start of a selection: a suggestion the address bar selected after the caret stays the browser's.
        let caret = client.selectedRange().location
        guard caret != NSNotFound, caret >= span else {
            // A field that can't hold the word (a hidden textarea) would get a wrong range.
            vietkey_reset()
            return false
        }
        client.insert(tail, replacing: NSRange(location: caret - span, length: span))
        return result.action == VIETKEY_REPLACE
    }

    func reset() {
        vietkey_reset()
    }
}
