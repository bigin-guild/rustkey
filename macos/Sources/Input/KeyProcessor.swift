import AppKit
import ApplicationServices
import CoreGraphics
import Foundation

final class KeyProcessor {
    private let injector = TextInjector()
    private let layout = CurrentKeyLayout()
    private let inputMethod: CurrentInputMethod
    private let keyFocus: KeyFocus
    private let sourceState: InputSourceState
    var onEscape: ((String) -> Void)?
    /// Whether the user's language is Vietnamese; English keys pass on either path.
    var vietnamese: () -> Bool = { true }

    init(
        inputMethod: CurrentInputMethod = CurrentInputMethod(),
        keyFocus: KeyFocus = KeyFocus(),
        sourceState: InputSourceState = InputSourceState()
    ) {
        self.inputMethod = inputMethod
        self.keyFocus = keyFocus
        self.sourceState = sourceState
    }

    /// True when the shell must swallow the original key; a REPLACE_AND_PASS injects but lets it through.
    func process(keycode: UInt16, flags: UInt64, secure: Bool, bundleID: String?, pid: pid_t) -> Bool {
        if inputMethod.passesThrough() {
            // The input method composes from these keys; a word begun before it is over.
            vietkey_reset()
            return false
        }
        let selected = inputMethod.rustkeySelected()
        let route = InputRoute.decide(
            adopted: sourceState.adopted(rustkeySelected: selected),
            rustkeySelected: selected,
            vietnamese: vietnamese(),
            secure: secure,
            bundleID: bundleID
        )
        guard route == .tap else {
            // Rustkey's input method types here, or Rustkey is off; a word begun on the tap is over.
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
        let target = keyFocus.target(frontmostBundleID: bundleID, frontmostPid: pid)
        if !injector.replace(
            backspaces: Int(result.backspaces),
            text: text,
            kept: Int(result.kept),
            strategy: InjectionStrategy.forBundleID(target.bundleID),
            pid: target.pid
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

/// The app that receives typed keys. Spotlight's panel takes them without
/// becoming the frontmost app, so text posted to the frontmost app lands behind it.
struct KeyFocus {
    var focusedPid: () -> pid_t? = KeyFocus.accessibilityFocusedPid

    func target(frontmostBundleID: String?, frontmostPid: pid_t) -> (bundleID: String?, pid: pid_t) {
        guard let pid = focusedPid(), pid > 0, pid != frontmostPid else {
            return (frontmostBundleID, frontmostPid)
        }
        return (NSRunningApplication(processIdentifier: pid)?.bundleIdentifier, pid)
    }

    // Asked only when a word is replaced; the timeout bounds an app that hangs.
    private static let systemWide: AXUIElement = {
        let element = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(element, 0.05)
        return element
    }()

    // An app busy with the last key (Spotlight searching) can fail the lookup
    // for a moment; the app that last answered still has the keys.
    private static var lastFocusedPid: pid_t?

    static func accessibilityFocusedPid() -> pid_t? {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(systemWide, kAXFocusedApplicationAttribute as CFString, &value)
        if error == .cannotComplete {
            return lastFocusedPid
        }
        var pid: pid_t = 0
        guard error == .success, let value, CFGetTypeID(value) == AXUIElementGetTypeID(),
              AXUIElementGetPid(value as! AXUIElement, &pid) == .success else {
            lastFocusedPid = nil
            return nil
        }
        lastFocusedPid = pid
        return pid
    }
}
