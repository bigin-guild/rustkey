import AppKit
import InputMethodKit

/// The input method's one engine, its settings and its learned words, shared by every client.
final class InputMethodState {
    static let shared = InputMethodState()

    let handler: InputKeyHandler
    /// Read when an app launches or quits, so the key path only reads a flag.
    private var rustkeyCompatible = true
    private let defaults = UserDefaults(suiteName: SharedSettings.domain) ?? .standard
    private var learned: LearnedWords?
    /// Keys rolled back once, held in memory only, as in Rustkey: typed text the user hasn't chosen to keep.
    private var rolledBackOnce: [String] = []

    private init() {
        var compatible: () -> Bool = { true }
        handler = InputKeyHandler(allowed: { compatible() })
        compatible = { [unowned self] in self.rustkeyCompatible }
        handler.onEscape = { [weak self] keys in self?.escapeRolledBack(keys) }
    }

    func start() {
        reload()
        DistributedNotificationCenter.default().addObserver(
            forName: SharedSettings.settingsChanged, object: nil, queue: .main
        ) { [weak self] _ in self?.reload() }
        checkRustkey()
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.checkRustkey() }
        }
    }

    private func checkRustkey() {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: SharedSettings.domain).map { app in
            // From disk, as the installer reads it: Bundle(url:) caches by path.
            let info = app.bundleURL.flatMap { NSDictionary(contentsOf: $0.appendingPathComponent("Contents/Info.plist")) }
            return info?["CFBundleVersion"] as? String ?? ""
        }
        let ours = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        rustkeyCompatible = InputRoute.rustkeyCompatible(ownVersion: ours, runningVersions: running)
    }

    func reload() {
        learned = SharedSettings.load(defaults: defaults, directory: LearnedWords.defaultDirectory())
        handler.reset()
    }

    // The second Escape over the same keys learns them, as Rustkey's own tap does.
    private func escapeRolledBack(_ keys: String) {
        guard let index = rolledBackOnce.firstIndex(of: keys) else {
            rolledBackOnce.append(keys)
            if rolledBackOnce.count > 100 {
                rolledBackOnce.removeFirst()
            }
            return
        }
        rolledBackOnce.remove(at: index)
        if learned?.add(keys) == true {
            SharedSettings.post(SharedSettings.learnedWordsChanged)
        }
    }
}

/// `IMKTextInput` seen through the handler's narrow view: the caret and one insert.
private final class Client: TextClient {
    private let client: IMKTextInput

    init(_ client: IMKTextInput) {
        self.client = client
    }

    // The frontmost app, not the client: Rustkey's tap steps aside by it, so a panel over a
    // browser (Spotlight) is the input method's to type in too.
    var bundleID: String? {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    }

    func selectedRange() -> NSRange {
        client.selectedRange()
    }

    func insert(_ text: String, replacing range: NSRange) {
        client.insertText(text, replacementRange: range)
    }
}

@objc(RustkeyInputController)
final class RustkeyInputController: IMKInputController {
    override func recognizedEvents(_ sender: Any!) -> Int {
        Int(NSEvent.EventTypeMask.keyDown.rawValue)
    }

    override func activateServer(_ sender: Any!) {
        // A notification may have been missed while another source was selected.
        InputMethodState.shared.reload()
    }

    override func deactivateServer(_ sender: Any!) {
        InputMethodState.shared.handler.reset()
    }

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let event, event.type == .keyDown, let client = sender as? IMKTextInput else {
            return false
        }
        // The character the layout types for the held Shift and Caps Lock, as the tap reads it.
        let ch = event.characters?.unicodeScalars.first?.value ?? 0
        return InputMethodState.shared.handler.handle(
            keycode: event.keyCode,
            character: ch,
            flags: UInt64(event.modifierFlags.rawValue),
            client: Client(client)
        )
    }
}
