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
        expect(labels == ["Typing", "Shortcuts", "Text", "General", "About"], "tab labels: \(labels)")
        let symbols = SettingsTab.allCases.map(\.symbol)
        expect(symbols == ["keyboard", "command", "book", "gearshape", "info.circle"], "tab symbols: \(symbols)")
        expect(controller.selectedTab == .typing, "Settings opens on \(controller.selectedTab.title), not Typing")
        expect(SettingsLayout.windowWidth == 420, "Settings width: \(SettingsLayout.windowWidth)")

        let full = AboutInfo.versionLine(["CFBundleShortVersionString": "0.1.0", "CFBundleVersion": "1"])
        expect(full == "Version 0.1.0 (1)", "version with a build: \(full)")
        let noBuild = AboutInfo.versionLine(["CFBundleShortVersionString": "0.1.0"])
        expect(noBuild == "Version 0.1.0", "version without a build: \(noBuild)")
        let none = AboutInfo.versionLine(nil)
        expect(none == "Version unknown", "no version: \(none)")
        expect(AboutInfo.license == "GNU GPL v3.0", "license: \(AboutInfo.license)")
        expect(
            AboutInfo.sourceURL.absoluteString == "https://github.com/bigin-guild/rustkey",
            "source link: \(AboutInfo.sourceURL)"
        )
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

        // Choosing VNI swaps the Quick toggles' subtitles to "Telex only", keeping window height fitted.
        controller.select(.typing)
        window.contentView?.layoutSubtreeIfNeeded()
        let telexHeight = window.contentLayoutRect.height
        state.setInputMethod(.vni)
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        let typingPane = tabs.tabViewItems[0].viewController?.view
        typingPane?.layoutSubtreeIfNeeded()
        let vniHeight = window.contentLayoutRect.height
        expect(abs(vniHeight - (typingPane?.fittingSize.height ?? 0)) < 1, "window \(vniHeight) vs Typing pane \(typingPane?.fittingSize.height ?? 0) under VNI")
        state.setInputMethod(.telex)
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        typingPane?.layoutSubtreeIfNeeded()
        expect(abs(window.contentLayoutRect.height - telexHeight) < 1, "Typing height changed after returning to Telex: \(telexHeight) → \(window.contentLayoutRect.height)")

        // Toggling Escape restore on Shortcuts changes the footer line count and refits the window.
        controller.select(.shortcuts)
        window.contentView?.layoutSubtreeIfNeeded()
        let shortcutsIndex = SettingsTab.allCases.firstIndex(of: .shortcuts) ?? 1
        let shortcutsPane = tabs.tabViewItems[shortcutsIndex].viewController?.view
        let escapeOnHeight = window.contentLayoutRect.height
        state.setEscapeRestores(false)
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        shortcutsPane?.layoutSubtreeIfNeeded()
        let escapeOffHeight = window.contentLayoutRect.height
        expect(abs(escapeOffHeight - (shortcutsPane?.fittingSize.height ?? 0)) < 1, "window \(escapeOffHeight) vs Shortcuts pane \(shortcutsPane?.fittingSize.height ?? 0) with Escape off")
        state.setEscapeRestores(true)
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        shortcutsPane?.layoutSubtreeIfNeeded()
        expect(abs(window.contentLayoutRect.height - escapeOnHeight) < 1, "Shortcuts height changed after restoring Escape: \(escapeOnHeight) → \(window.contentLayoutRect.height)")

        // Objects made outside a pool would stay alive and hide a leak.
        let presenter = SettingsPresenter(state: state)
        expect(presenter.controller == nil, "Settings was built before it was opened")
        func waitForRelease() {
            let deadline = Date().addingTimeInterval(2)
            while presenter.controller != nil && Date() < deadline {
                RunLoop.main.run(until: Date().addingTimeInterval(0.01))
            }
        }
        let movedTop = NSPoint(x: 140, y: 620)
        weak var first: SettingsWindowController?
        autoreleasepool {
            presenter.present()
            first = presenter.controller
            expect(first?.window?.isVisible == true, "Settings did not open")
            presenter.present()
            expect(presenter.controller === first, "a second Settings… built another window")
            first?.select(.shortcuts)
            first?.window?.setFrameTopLeftPoint(movedTop)
            first?.window?.performClose(nil)
        }
        waitForRelease()
        expect(presenter.controller == nil, "closing Settings kept its controller")
        expect(first == nil, "the closed Settings window was not freed")

        weak var second: SettingsWindowController?
        autoreleasepool {
            presenter.present()
            second = presenter.controller
            expect(second?.window?.isVisible == true, "Settings did not open again")
            expect(second?.selectedTab == .shortcuts, "a reopened Settings lost its tab: \(String(describing: second?.selectedTab))")
            if let frame = second?.window?.frame {
                let top = NSPoint(x: frame.minX, y: frame.maxY)
                expect(abs(top.x - movedTop.x) < 1 && abs(top.y - movedTop.y) < 1, "a reopened Settings lost its place: \(top)")
            }
            // "Settings…" again before the release runs keeps the window.
            second?.window?.performClose(nil)
            presenter.present()
        }
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        expect(presenter.controller === second, "reopening during the release built another window")
        expect(presenter.controller?.window?.isVisible == true, "reopening during the release closed Settings")

        failures += refusalAnnouncementFailures()
        if failures > 0 {
            exit(1)
        }
        print("settings window tests: all cases pass")
    }

    // A refusal changes only the line under the fields, so VoiceOver must be told
    // that line, each time; an accepted entry says nothing.
    static func refusalAnnouncementFailures() -> Int {
        var failures = 0
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }
        var heard: [String] = []
        let post = Announcement.post
        Announcement.post = { heard.append($0) }
        defer { Announcement.post = post }

        let name = "dev.rustkey.announce-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let learned = directory.appendingPathComponent("learned")
        let abbreviations = directory.appendingPathComponent("abbreviations")
        try? FileManager.default.createDirectory(at: learned, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: abbreviations, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        // A file where the folder was: no save can make the folder again.
        func breakSaving(_ folder: URL) {
            try? FileManager.default.removeItem(at: folder)
            FileManager.default.createFile(atPath: folder.path, contents: Data())
        }
        let state = AppState(defaults: defaults, learnedDirectory: learned, abbreviationsDirectory: abbreviations)

        let word = LearnedWordDraft()
        word.word = "a b"
        LearnedWordsSheet.add(word, to: state)
        LearnedWordsSheet.add(word, to: state)
        expect(heard == [LearnedWordsCopy.notOneWord, LearnedWordsCopy.notOneWord], "a refused learned word, twice, announced \(heard)")
        heard = []
        word.word = "rows"
        LearnedWordsSheet.add(word, to: state)
        expect(heard.isEmpty, "a learned word that was added announced \(heard)")
        breakSaving(learned)
        LearnedWordsSheet.remove("rows", draft: word, from: state)
        expect(heard == [LearnedWordsCopy.notSaved], "a learned word that couldn't be removed announced \(heard)")

        heard = []
        // AC-001, AC-002: only a refused Add beeps, once per click.
        var beeps = 0
        AbbreviationsSheet.beep = { beeps += 1 }
        let entry = AbbreviationDraft()
        entry.shortcut = "a b"
        entry.expansion = "anh bạn"
        AbbreviationsSheet.add(entry, to: state)
        AbbreviationsSheet.add(entry, to: state)
        expect(
            heard == [AbbreviationsCopy.message(.invalidEntry), AbbreviationsCopy.message(.invalidEntry)],
            "a refused abbreviation, twice, announced \(heard)"
        )
        expect(beeps == 2, "a refused abbreviation, twice, beeped \(beeps) time(s)")
        expect(entry.shortcut == "a b" && entry.expansion == "anh bạn", "a refused abbreviation cleared the fields")
        heard = []
        beeps = 0
        entry.shortcut = "ab"
        AbbreviationsSheet.add(entry, to: state)
        expect(heard.isEmpty, "an abbreviation that was added announced \(heard)")
        expect(beeps == 0, "an abbreviation that was added beeped")
        AbbreviationsSheet.importFile(directory.appendingPathComponent("missing.tsv"), to: state)
        expect(heard == [AbbreviationsCopy.message(.invalidImport(line: 0))], "a refused import announced \(heard)")
        heard = []
        breakSaving(abbreviations)
        AbbreviationsSheet.remove("ab", from: state)
        expect(heard == [AbbreviationsCopy.message(.notSaved)], "an abbreviation that couldn't be removed announced \(heard)")
        heard = []
        AbbreviationsSheet.restoreDefaults(to: state)
        expect(heard == [AbbreviationsCopy.message(.notSaved)], "defaults that couldn't be restored announced \(heard)")
        expect(beeps == 0, "a refused Import, Remove or Restore Defaults beeped \(beeps) time(s)")
        return failures
    }
}
