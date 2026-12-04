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
        guard let tabs = window.contentViewController as? NSTabViewController else {
            print("FAIL the Settings window has no tab controller")
            exit(1)
        }
        var failures = 0
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }

        expect(tabs.tabStyle == .toolbar, "tabs are not toolbar tabs")
        expect(window.toolbarStyle == .preference, "the toolbar is not in the preference style")
        let labels = tabs.tabViewItems.map(\.label)
        expect(labels == ["General", "Typing", "Shortcuts", "Learned Words"], "tab labels: \(labels)")
        let symbols = SettingsTab.allCases.map(\.symbol)
        expect(symbols == ["gearshape", "keyboard", "command", "book"], "tab symbols: \(symbols)")
        for item in tabs.tabViewItems {
            expect(item.image != nil, "\(item.label) has no icon")
        }

        var heights: Set<Int> = []
        for (index, tab) in SettingsTab.allCases.enumerated() {
            controller.select(tab)
            window.contentView?.layoutSubtreeIfNeeded()
            let rect = window.contentLayoutRect
            let pane = tabs.tabViewItems[index].viewController?.view.fittingSize ?? .zero
            expect(tabs.selectedTabViewItemIndex == index, "\(tab.title) was not selected")
            expect(window.title == tab.title, "\(tab.title) title: \(window.title)")
            expect(abs(rect.width - SettingsLayout.windowWidth) < 1, "\(tab.title) is \(rect.width) pt wide")
            expect(pane.height > 60, "\(tab.title) pane is \(pane.height) pt high")
            expect(abs(rect.height - pane.height) < 1, "\(tab.title) window \(rect.height) pt for a \(pane.height) pt pane")
            heights.insert(Int(rect.height.rounded()))
        }
        expect(heights.count > 1, "every tab has the same height: \(heights)")

        if failures > 0 {
            exit(1)
        }
        print("settings window tests: all cases pass")
    }
}
