import AppKit
import ApplicationServices

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var tap: EventTapManager?
    private var state: AppState?
    private var menuBar: MenuBar?
    private var settings: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        guard AXIsProcessTrustedWithOptions(options as CFDictionary) else {
            report("Rustkey needs Accessibility permission: System Settings → Privacy & Security → Accessibility, then relaunch.")
            NSApp.terminate(nil)
            return
        }

        let manager = EventTapManager()
        // The engine exists before the persisted mode and tone style are applied.
        vietkey_init(0)
        let state = AppState(learnedDirectory: LearnedWords.defaultDirectory())
        self.state = state
        manager.onAppChange = { state.frontmostChanged(bundleID: $0) }
        manager.onModeToggle = { state.toggleMode() }
        manager.onEscapeWord = { state.learn($0) }
        guard manager.start() else {
            report("Rustkey could not create the event tap. Check Accessibility permission and relaunch.")
            NSApp.terminate(nil)
            return
        }
        tap = manager

        let settings = SettingsWindowController(state: state)
        self.settings = settings
        menuBar = MenuBar(state: state, openSettings: { settings.present() })
    }

    private func report(_ message: String) {
        FileHandle.standardError.write(Data((message + "\n").utf8))
    }
}
