import CoreGraphics
import Foundation

final class TextInjector {
    /// Tags events this app posts so the tap can ignore them.
    static let marker: Int64 = 0x5253_544B

    private let post: (CGEvent, pid_t) -> Void

    init(post: @escaping (CGEvent, pid_t) -> Void = { $0.postToPid($1) }) {
        self.post = post
    }

    /// False when there is no target or an event cannot be created, so the
    /// caller can resync the engine's word.
    func replace(backspaces: Int, text: String, kept: Int, strategy: InjectionStrategy, pid: pid_t) -> Bool {
        guard pid > 0 else {
            return false
        }
        let (backspaces, text) = InjectionStrategy.edit(
            strategy,
            backspaces: backspaces,
            text: text,
            kept: kept
        )
        let effective = InjectionStrategy.effective(
            strategy,
            backspaces: backspaces,
            characters: text.count
        )
        let delay = useconds_t(effective.delayMilliseconds) * 1000
        let source = CGEventSource(stateID: .combinedSessionState)

        if effective == .selectThenRetype && backspaces > 0 && !text.isEmpty {
            guard postSelectLeft(flags: [.maskShift, .maskAlternate], source: source, pid: pid) else {
                return false
            }
        } else if effective == .selectChangedTail && backspaces > 0 && !text.isEmpty {
            // Chromium's address bar spends a Backspace on its inline suggestion;
            // a selection replaces the letters, and only the changed ones show selected.
            for _ in 0..<backspaces {
                guard postSelectLeft(flags: .maskShift, source: source, pid: pid) else {
                    return false
                }
            }
        } else if effective == .pauseBeforeText {
            for _ in 0..<backspaces {
                guard postDelete(source: source, pid: pid) else {
                    return false
                }
            }
            if backspaces > 0 && !text.isEmpty {
                usleep(delay)
            }
        } else {
            for _ in 0..<backspaces {
                guard postDelete(source: source, pid: pid) else {
                    return false
                }
                if delay > 0 {
                    usleep(delay)
                }
            }
        }

        guard !text.isEmpty else {
            return true
        }
        switch effective {
        case .perCharacter, .slowPerCharacter:
            let characterCount = text.count
            for (index, character) in text.enumerated() {
                guard postText(String(character), source: source, pid: pid) else {
                    return false
                }
                if index < characterCount - 1 {
                    usleep(delay)
                }
            }
            return true
        case .normal, .selectThenRetype, .selectChangedTail, .pauseBeforeText:
            return postText(text, source: source, pid: pid)
        }
    }

    private func postText(_ text: String, source: CGEventSource?, pid: pid_t) -> Bool {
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
        post(down, pid: pid)
        post(up, pid: pid)
        return true
    }

    private func postDelete(source: CGEventSource?, pid: pid_t) -> Bool {
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: 0x33, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: 0x33, keyDown: false) else {
            return false
        }
        mark(down)
        mark(up)
        post(down, pid: pid)
        post(up, pid: pid)
        return true
    }

    private func postSelectLeft(flags: CGEventFlags, source: CGEventSource?, pid: pid_t) -> Bool {
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: 0x7B, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: 0x7B, keyDown: false) else {
            return false
        }
        down.flags = flags
        up.flags = flags
        mark(down)
        mark(up)
        post(down, pid: pid)
        post(up, pid: pid)
        return true
    }

    private func post(_ event: CGEvent, pid: pid_t) {
        post(event, pid)
    }

    private func mark(_ event: CGEvent) {
        event.setIntegerValueField(.eventSourceUserData, value: TextInjector.marker)
    }
}
