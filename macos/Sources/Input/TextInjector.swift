import CoreGraphics
import Foundation

final class TextInjector {
    /// Tags events this app posts so the tap can ignore them.
    static let marker: Int64 = 0x5253_544B

    /// False when an event could not be created, so the caller can resync.
    func replace(backspaces: Int, text: String) -> Bool {
        let source = CGEventSource(stateID: .combinedSessionState)
        for _ in 0..<backspaces where !postDelete(source: source) {
            return false
        }
        guard !text.isEmpty else {
            return true
        }
        let units = Array(text.utf16)
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false) else {
            return false
        }
        units.withUnsafeBufferPointer { buffer in
            down.keyboardSetUnicodeString(stringLength: buffer.count, unicodeString: buffer.baseAddress)
            up.keyboardSetUnicodeString(stringLength: buffer.count, unicodeString: buffer.baseAddress)
        }
        mark(down)
        mark(up)
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
        return true
    }

    private func postDelete(source: CGEventSource?) -> Bool {
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: 0x33, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: 0x33, keyDown: false) else {
            return false
        }
        mark(down)
        mark(up)
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
        return true
    }

    private func mark(_ event: CGEvent) {
        event.setIntegerValueField(.eventSourceUserData, value: TextInjector.marker)
    }
}
