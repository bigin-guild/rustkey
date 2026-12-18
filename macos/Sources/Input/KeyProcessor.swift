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
        if keycode == 53,
           KeyFocus.escapeCloses(keyFocus.target(frontmostBundleID: bundleID, frontmostPid: pid).bundleID) {
            // Escape there closes what has the keys; giving them back would teach the word.
            vietkey_reset()
            return false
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
            strategy: InjectionStrategy.forBundleID(target.bundleID, webKit: InputRoute.isWebKitTarget(bundleID: target.bundleID, pid: target.pid)),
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
        openPanel: @escaping (_ frontmostPid: pid_t) -> pid_t? = { OpenPanels.shared.panel(for: $0) }
    ) {
        self.lookup = lookup
        self.openPanel = openPanel
    }

    /// Spotlight and open and save panels, where Escape closes what has the keys.
    static func escapeCloses(_ bundleID: String?) -> Bool {
        guard let id = bundleID?.lowercased() else {
            return false
        }
        return ["com.apple.campo", "com.apple.spotlight", "com.apple.appkit.xpc.openandsavepanelservice"].contains(id)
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
            // An open panel fails the lookup too (TextEdit's); what its notifications
            // said is newer than the last answer, which may be Spotlight's.
            if let panel = openPanel(frontmostPid) {
                return (NSRunningApplication(processIdentifier: panel)?.bundleIdentifier, panel)
            }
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

}

/// The open and save panels whose field has the keys. A panel runs in its own process
/// and draws in an app's window, so keys posted to that app never reach it. What each
/// panel holds is kept from its own Accessibility notifications, so an ordinary
/// replacement asks no process; the tap and the notifications share the main run loop.
final class OpenPanels {
    static let shared: OpenPanels = {
        let panels = OpenPanels()
        panels.startWatching()
        return panels
    }()
    private static let serviceBundleID = "com.apple.appkit.xpc.openAndSavePanelService"

    private let focusedOwner: (_ panel: pid_t) -> KeyFocus.Lookup
    // The app whose field each panel process holds.
    private var owners: [pid_t: pid_t] = [:]
    private var observers: [pid_t: AXObserver] = [:]
    private var launches: NSKeyValueObservation?

    init(focusedOwner: @escaping (_ panel: pid_t) -> KeyFocus.Lookup = OpenPanels.accessibilityFocusedOwner) {
        self.focusedOwner = focusedOwner
    }

    private func startWatching() {
        // A panel process starts when an app first opens a panel, and outlives it.
        launches = NSWorkspace.shared.observe(\.runningApplications) { [weak self] _, _ in
            DispatchQueue.main.async { self?.watchPanels() }
        }
        watchPanels()
    }

    /// The panel process with the keys for the frontmost app. Asked once more, since a
    /// word sent to a panel that closed unnoticed would be lost; a panel busy with the
    /// last key keeps what its notifications said.
    func panel(for frontmostPid: pid_t) -> pid_t? {
        guard let panel = owners.first(where: { $0.value == frontmostPid })?.key else {
            return nil
        }
        switch focusedOwner(panel) {
        case .app(frontmostPid), .busy:
            return panel
        case .app, .none:
            owners[panel] = nil
            return nil
        }
    }

    func refresh(panel: pid_t) {
        switch focusedOwner(panel) {
        case .app(let owner):
            owners[panel] = owner
        case .none:
            owners[panel] = nil
        case .busy:
            // Between the notifications of an opening or closing panel; the last one decides.
            break
        }
    }

    private func watchPanels() {
        let running = Set(NSWorkspace.shared.runningApplications
            .filter { $0.bundleIdentifier == Self.serviceBundleID }
            .map(\.processIdentifier))
        for (pid, observer) in observers where !running.contains(pid) {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
            observers[pid] = nil
            owners[pid] = nil
        }
        for pid in running where observers[pid] == nil {
            var observer: AXObserver?
            guard AXObserverCreate(pid, Self.notified, &observer) == .success, let observer else {
                continue
            }
            let element = AXUIElementCreateApplication(pid)
            let refcon = Unmanaged.passUnretained(self).toOpaque()
            for notification in [kAXFocusedUIElementChangedNotification, kAXWindowCreatedNotification] {
                AXObserverAddNotification(observer, element, notification as CFString, refcon)
            }
            CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
            observers[pid] = observer
            refresh(panel: pid)
        }
    }

    // A panel's elements report the pid of the app it draws in, so the panel process
    // is the one its observer was made for.
    private static let notified: AXObserverCallback = { observer, _, _, refcon in
        guard let refcon else {
            return
        }
        let panels = Unmanaged<OpenPanels>.fromOpaque(refcon).takeUnretainedValue()
        guard let panel = panels.observers.first(where: { $0.value == observer })?.key else {
            return
        }
        panels.refresh(panel: panel)
    }

    static func accessibilityFocusedOwner(panel: pid_t) -> KeyFocus.Lookup {
        let element = AXUIElementCreateApplication(panel)
        AXUIElementSetMessagingTimeout(element, 0.05)
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, kAXFocusedUIElementAttribute as CFString, &value)
        if error == .cannotComplete {
            return .busy
        }
        var owner: pid_t = 0
        guard error == .success, let value, CFGetTypeID(value) == AXUIElementGetTypeID(),
              AXUIElementGetPid(value as! AXUIElement, &owner) == .success else {
            return .none
        }
        return .app(owner)
    }
}
