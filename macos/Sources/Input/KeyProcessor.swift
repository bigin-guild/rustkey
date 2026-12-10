import AppKit
import ApplicationServices
import CoreGraphics
import Foundation

final class KeyProcessor {
    private let injector = TextInjector()
    private let layout = CurrentKeyLayout()
    private let inputMethod: CurrentInputMethod
    private let keyFocus: KeyFocus
    var onEscape: ((String) -> Void)?
    /// Whether the user's language is Vietnamese; English keys pass on either path.
    var vietnamese: () -> Bool = { true }

    init(inputMethod: CurrentInputMethod = CurrentInputMethod(), keyFocus: KeyFocus = KeyFocus()) {
        self.inputMethod = inputMethod
        self.keyFocus = keyFocus
    }

    /// True when the shell must swallow the original key; a REPLACE_AND_PASS injects but lets it through.
    func process(keycode: UInt16, flags: UInt64, secure: Bool, bundleID: String?, pid: pid_t) -> Bool {
        let source = inputMethod.current()
        if source.passesThrough {
            // The input method composes from these keys; a word begun before it is over.
            vietkey_reset()
            return false
        }
        let route = InputRoute.decide(
            rustkeySelected: source.rustkeySelected,
            vietnamese: vietnamese(),
            secure: secure,
            bundleID: bundleID
        )
        guard route == .tap else {
            // Rustkey's input method types here; a word begun on the tap is over.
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
final class KeyFocus {
    enum Lookup: Equatable {
        case app(pid_t)
        case none
        /// The focused app did not answer in time.
        case busy
    }

    private let lookup: () -> Lookup
    private let openPanel: (_ frontmostPid: pid_t) -> pid_t?
    // An app busy with the last key (Spotlight searching) can fail the lookup for a
    // moment, and the app that last answered still has the keys; but only while the
    // same app is frontmost, or the word lands in the app used before.
    private var lastAnswer: (pid: pid_t, frontmostPid: pid_t)?

    init(
        lookup: @escaping () -> Lookup = KeyFocus.accessibilityLookup,
        openPanel: @escaping (_ frontmostPid: pid_t) -> pid_t? = KeyFocus.accessibilityOpenPanel
    ) {
        self.lookup = lookup
        self.openPanel = openPanel
    }

    func target(frontmostBundleID: String?, frontmostPid: pid_t) -> (bundleID: String?, pid: pid_t) {
        let focused: pid_t?
        switch lookup() {
        case .app(let pid):
            lastAnswer = (pid, frontmostPid)
            focused = pid
        case .none:
            lastAnswer = nil
            focused = nil
        case .busy:
            focused = lastAnswer?.frontmostPid == frontmostPid ? lastAnswer?.pid : nil
        }
        guard let pid = focused, pid > 0, pid != frontmostPid else {
            // While an open or save panel has the keys, the lookup names the frontmost
            // app or fails; only the panel's own process knows.
            if let panel = openPanel(frontmostPid) {
                return (NSRunningApplication(processIdentifier: panel)?.bundleIdentifier, panel)
            }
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

    static func accessibilityLookup() -> Lookup {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(systemWide, kAXFocusedApplicationAttribute as CFString, &value)
        if error == .cannotComplete {
            return .busy
        }
        var pid: pid_t = 0
        guard error == .success, let value, CFGetTypeID(value) == AXUIElementGetTypeID(),
              AXUIElementGetPid(value as! AXUIElement, &pid) == .success else {
            return .none
        }
        return .app(pid)
    }

    private static let panelServiceBundleID = "com.apple.appkit.xpc.openAndSavePanelService"

    /// The process of an open or save panel whose field has the keys. The panel draws in
    /// the frontmost app's window, and keys posted to that app never reach it. A panel
    /// process can outlive its panel, and another app's panel can stay open behind.
    static func accessibilityOpenPanel(frontmostPid: pid_t) -> pid_t? {
        for service in NSWorkspace.shared.runningApplications where service.bundleIdentifier == panelServiceBundleID {
            let panel = AXUIElementCreateApplication(service.processIdentifier)
            AXUIElementSetMessagingTimeout(panel, 0.05)
            var value: CFTypeRef?
            var owner: pid_t = 0
            guard AXUIElementCopyAttributeValue(panel, kAXFocusedUIElementAttribute as CFString, &value) == .success,
                  let value, CFGetTypeID(value) == AXUIElementGetTypeID(),
                  AXUIElementGetPid(value as! AXUIElement, &owner) == .success,
                  owner == frontmostPid else {
                continue
            }
            return service.processIdentifier
        }
        return nil
    }
}
