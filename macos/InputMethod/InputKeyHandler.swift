import Carbon
import Foundation

/// The part of an input method client the handler uses: the caret and one insert, never the text.
protocol TextClient: AnyObject {
    /// The app Rustkey's tap routes keys by.
    var bundleID: String? { get }
    func selectedRange() -> NSRange
    func insert(_ text: String, replacing range: NSRange)
}

/// Turns keys in Chromium browsers and WebKit apps into one `insertText` per replacement.
final class InputKeyHandler {
    private let secure: () -> Bool
    private let allowed: () -> Bool
    private let executable: (String) -> URL?
    /// Where the caret is after the word's own keys; another place means a click, a paste or a
    /// drag moved it, which this process never sees as a key.
    private var expectedCaret: Int?
    /// Google Docs reports the same caret at every key: a caret that hasn't moved since the word
    /// began continues it, until the word's keys move it.
    private var pinnedCaret: Int?
    /// Chrome keeps reporting the caret from before Select All until a key is typed over the
    /// selection, so after a move this process can't follow, the word's second key starts the check.
    private var caretSettling = false
    var onEscape: ((String) -> Void)?

    init(
        secure: @escaping () -> Bool = { IsSecureEventInputEnabled() },
        allowed: @escaping () -> Bool = { true },
        executable: @escaping (String) -> URL? = InputRoute.runningExecutable
    ) {
        self.secure = secure
        self.allowed = allowed
        self.executable = executable
    }

    /// True when the key is consumed; false lets it reach the app as typed.
    func handle(keycode: UInt16, character: UInt32, flags: UInt64, client: TextClient) -> Bool {
        guard allowed(), InputRoute.typesThroughInputMethod(client.bundleID, executable: executable) else {
            // Rustkey's tap types in every other app, and an older Rustkey's tap types here too;
            // a word held here would be stale.
            reset()
            return false
        }
        let range = client.selectedRange()
        let caret = range.location
        let continues = expectedCaret.map { caret == $0 || caret == pinnedCaret } ?? false
        if expectedCaret != nil, !continues {
            vietkey_reset()
        }
        if !continues {
            pinnedCaret = caret
        } else if caret != pinnedCaret {
            pinnedCaret = nil
        }
        let result = vietkey_process_char(keycode, character, flags, secure() ? 1 : 0)
        guard result.action != VIETKEY_PASS_THROUGH else {
            // A key that moves the caret somewhere unknown (Return, an arrow, a shortcut) has
            // already ended the word in the engine.
            let next = Self.caret(after: keycode, character: character, flags: flags, at: range)
            let settling = expectedCaret == nil && !caretSettling && next != nil
            expectedCaret = settling ? nil : next
            caretSettling = settling
            return false
        }
        caretSettling = false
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
        // The start of a selection: the address bar's suggestion selected after the caret goes with
        // the letters, as a typed key replaces a selection; Chrome keeps it as text otherwise.
        guard caret != NSNotFound, caret >= span else {
            // A field that can't hold the word (a hidden textarea) would get a wrong range.
            reset()
            return false
        }
        client.insert(tail, replacing: NSRange(location: caret - span, length: span + range.length))
        let inserted = caret - span + tail.utf16.count
        guard result.action == VIETKEY_REPLACE else {
            // The ending key reaches the app too, after the insert.
            expectedCaret = Self.caret(after: keycode, character: character, flags: flags,
                                       at: NSRange(location: inserted, length: 0))
            return false
        }
        expectedCaret = inserted
        return true
    }

    func reset() {
        vietkey_reset()
        expectedCaret = nil
        pinnedCaret = nil
        caretSettling = false
    }

    /// Where a key the app receives leaves the caret: one past a typed character, one back for
    /// Backspace; nil for anything else (arrows, shortcuts, Return).
    private static func caret(after keycode: UInt16, character: UInt32, flags: UInt64, at range: NSRange) -> Int? {
        let shortcut: UInt64 = 0x100000 | 0x40000 // Command, Control
        guard flags & shortcut == 0, range.location != NSNotFound else {
            return nil
        }
        if keycode == UInt16(kVK_Delete) {
            return range.length > 0 ? range.location : max(range.location - 1, 0)
        }
        // Arrows and function keys type nothing: AppKit gives them characters at U+F700 and up.
        guard character >= 0x20, character != 0x7f, !(0xF700...0xF8FF).contains(character) else {
            return nil
        }
        return range.location + 1
    }
}
