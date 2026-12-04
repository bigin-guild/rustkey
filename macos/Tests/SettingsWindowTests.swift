import AppKit
import SwiftUI

@main
struct SettingsWindowTests {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        vietkey_init(0)
        let name = "dev.rustkey.settings-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let state = AppState(defaults: defaults)
        let controller = SettingsWindowController(state: state)
        guard let window = controller.window else {
            print("FAIL no Settings window")
            exit(1)
        }
        window.contentView?.layoutSubtreeIfNeeded()
        let rect = window.contentLayoutRect
        var failures = 0
        if rect.width < 360 {
            print("FAIL Settings window is \(rect.width) pt wide")
            failures += 1
        }
        if rect.height < 180 {
            print("FAIL Settings window is \(rect.height) pt high")
            failures += 1
        }
        if failures > 0 {
            exit(1)
        }
        print("settings window tests: all cases pass")
    }
}
