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
        // The prompt adds Rustkey to the Accessibility list. Without the
        // permission the app waits in the menu bar; the tap's watchdog starts
        // typing once it is on, so no alert of ours competes with the system's.
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)

        let manager = EventTapManager()
        // The engine exists before the persisted mode and tone style are applied.
        vietkey_init(0)
        let state = AppState(learnedDirectory: LearnedWords.defaultDirectory())
        self.state = state
        manager.onAppChange = { state.frontmostChanged(bundleID: $0) }
        manager.onModeToggle = { state.toggleMode() }
        manager.onEscapeWord = { state.learn($0) }
        manager.shortcuts = { state.shortcuts }
        guard manager.start() else {
            fail(with: .tapFailed)
            return
        }
        tap = manager

        menuBar = MenuBar(state: state, openSettings: { [weak self] in self?.presentSettings(state: state) })
    }

    // Built on first use: SwiftUI's runtime costs about 10 MB once a hosting
    // view exists, and most sessions never open Settings.
    private func presentSettings(state: AppState) {
        let settings = self.settings ?? SettingsWindowController(state: state)
        self.settings = settings
        settings.present()
    }

    // Launched from Finder there is no terminal, so the reason must be shown;
    // the stderr line still reaches a terminal launch.
    private func fail(with notice: PermissionNotice) {
        FileHandle.standardError.write(Data((notice.title + ": " + notice.message + "\n").utf8))
        // An accessory app is never frontmost on its own; the alert must be.
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = notice.title
        alert.informativeText = notice.message
        alert.addButton(withTitle: "Open System Settings")
        // NSAlert binds Escape only to a button titled "Cancel".
        alert.addButton(withTitle: "Quit").keyEquivalent = "\u{1b}"
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(notice.settingsURL)
        }
        NSApp.terminate(nil)
    }
}
