import AppKit
import ApplicationServices

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var tap: EventTapManager?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        guard AXIsProcessTrustedWithOptions(options as CFDictionary) else {
            report("Rustkey needs Accessibility permission: System Settings → Privacy & Security → Accessibility, then relaunch.")
            NSApp.terminate(nil)
            return
        }

        let manager = EventTapManager()
        // 0 = old (UniKey) tone style until Settings exist.
        vietkey_init(0)
        guard manager.start() else {
            report("Rustkey could not create the event tap. Check Accessibility permission and relaunch.")
            NSApp.terminate(nil)
            return
        }
        tap = manager
    }

    private func report(_ message: String) {
        FileHandle.standardError.write(Data((message + "\n").utf8))
    }
}
