import AppKit
import InputMethodKit

@objc(RustkeyProofController)
final class RustkeyProofController: IMKInputController {
    override func recognizedEvents(_ sender: Any!) -> Int {
        Int(NSEvent.EventTypeMask.keyDown.rawValue)
    }

    override func activateServer(_ sender: Any!) {
        vietkey_reset()
    }

    override func deactivateServer(_ sender: Any!) {
        vietkey_reset()
    }

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let event, event.type == .keyDown, let client = sender as? IMKTextInput else {
            return false
        }
        let flags = UInt64(event.modifierFlags.rawValue)
        if event.modifierFlags.intersection([.command, .control, .option]).isEmpty == false {
            vietkey_reset()
            return false
        }
        let ch = event.characters?.unicodeScalars.first?.value ?? 0
        let result = vietkey_process_char(event.keyCode, ch, flags, 0)
        guard result.action != VIETKEY_PASS_THROUGH else {
            return false
        }
        let text = result.text.map { String(cString: $0) } ?? ""
        let backspaces = Int(result.backspaces)
        let kept = min(Int(result.kept), backspaces)
        // Precomposed Vietnamese: one scalar is one UTF-16 unit (the proof's limit).
        let tail = String(String.UnicodeScalarView(text.unicodeScalars.dropFirst(kept)))
        let span = backspaces - kept
        let selected = client.selectedRange()
        let marked = client.markedRange()
        let length = client.length()
        let app = client.bundleIdentifier() ?? "-"
        let caret = selected.location
        // A terminal's hidden input field holds no document: the caret sits past its length.
        let terminalStyle = false
        _ = (marked, length, app)
        if false { ProofLog.write("\(app) sel=\(selected.location),\(selected.length) marked=\(marked.location),\(marked.length) len=\(length) span=\(span) tail=\(tail.unicodeScalars.count) mode=\(terminalStyle ? "del" : "range")") }
        if terminalStyle {
            client.insertText(String(repeating: "\u{7f}", count: span) + tail, replacementRange: NSRange(location: NSNotFound, length: 0))
            return result.action == VIETKEY_REPLACE
        }
        guard caret != NSNotFound, caret >= span else {
            vietkey_reset()
            return false
        }
        client.insertText(tail, replacementRange: NSRange(location: caret - span, length: span))
        return result.action == VIETKEY_REPLACE
    }
}

enum ProofLog {
    static let url = URL(fileURLWithPath: "/Users/tammai/Library/Logs/RustkeyProof.log")
    static func write(_ line: String) {
        let data = Data((line + "\n").utf8)
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            try? data.write(to: url)
        }
    }
}

vietkey_init(0)
guard let bundleID = Bundle.main.bundleIdentifier,
      let connection = Bundle.main.infoDictionary?["InputMethodConnectionName"] as? String,
      IMKServer(name: connection, bundleIdentifier: bundleID) != nil else {
    exit(1)
}
NSApplication.shared.run()
