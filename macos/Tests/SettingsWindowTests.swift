import AppKit
import SwiftUI

@main
struct SettingsWindowTests {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        vietkey_init(0)
        let defaults = freshDefaults()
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

        // AC-001..004: General offers the Rustkey input source only while it isn't added.
        do {
            var added = false
            var reads = 0
            let sourceName = "dev.rustkey.settings-tests.source.\(UUID().uuidString)"
            let sourceDefaults = UserDefaults(suiteName: sourceName)!
            defer { sourceDefaults.removePersistentDomain(forName: sourceName) }
            let sourceState = AppState(defaults: sourceDefaults, inputSourceAdded: {
                reads += 1
                return added
            })
            expect(reads == 0, "AppState read the input source before Settings opened")
            let sourceController = SettingsWindowController(state: sourceState)
            // Read before the first fit, so a window opening straight on General is sized for the section.
            expect(reads == 1 && !sourceState.inputSourceAdded, "opening Settings didn't read the input source: \(reads) read(s)")
            sourceController.select(.general)
            let generalIndex = SettingsTab.allCases.firstIndex(of: .general) ?? 3
            let generalPane = sourceController.window?.contentViewController
                .flatMap { $0 as? NSTabViewController }?.tabViewItems[generalIndex].viewController?.view
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            generalPane?.layoutSubtreeIfNeeded()
            expect(reads >= 1 && !sourceState.inputSourceAdded, "General didn't read the input source: \(reads) read(s)")
            let withRow = sourceController.window?.contentLayoutRect.height ?? 0
            expect(abs(withRow - (generalPane?.fittingSize.height ?? 0)) < 1,
                   "window \(withRow) vs General \(generalPane?.fittingSize.height ?? 0) with the input source row")
            added = true
            NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: sourceController.window)
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            generalPane?.layoutSubtreeIfNeeded()
            let withoutRow = sourceController.window?.contentLayoutRect.height ?? 0
            expect(sourceState.inputSourceAdded, "coming back to Settings didn't read the input source again")
            expect(withoutRow < withRow - 20, "the input source row stayed after it was added: \(withRow) → \(withoutRow)")
            expect(abs(withoutRow - (generalPane?.fittingSize.height ?? 0)) < 1,
                   "window \(withoutRow) vs General \(generalPane?.fittingSize.height ?? 0) without the input source row")
            expect(InputSourceCopy.keyboardSettings.absoluteString == "x-apple.systempreferences:com.apple.Keyboard-Settings.extension",
                   "the button opens \(InputSourceCopy.keyboardSettings)")
            let vietnamese = Bundle(path: "macos/Resources/vi.lproj")
            for text in [InputSourceCopy.section, InputSourceCopy.button, InputSourceCopy.footer] {
                let translated = vietnamese?.localizedString(forKey: text, value: nil, table: nil)
                expect(translated != nil && translated != text, "no Vietnamese for \(text)")
            }
        }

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
        failures += confirmationAlertFailures()
        if failures > 0 {
            exit(1)
        }
        print("settings window tests: all cases pass")
    }

    static func confirmationAlertFailures() -> Int {
        var failures = 0
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }
        let alert = confirmationAlert(title: "Remove it?", message: "It is removed.", confirm: "Remove")
        expect(alert.alertStyle == .warning, "a confirmation isn't a warning")
        expect(alert.messageText == "Remove it?" && alert.informativeText == "It is removed.", "a confirmation's text: \(alert.messageText), \(alert.informativeText)")
        let buttons = alert.buttons
        expect(buttons.count == 2, "a confirmation has \(buttons.count) buttons")
        if buttons.count == 2 {
            expect(buttons[0].title == "Remove" && buttons[0].hasDestructiveAction, "the confirm button: \(buttons[0].title)")
            expect(buttons[0].keyEquivalent == "\r", "Return doesn't confirm")
            expect(buttons[1].title == NSLocalizedString("Cancel", comment: ""), "the second button: \(buttons[1].title)")
            expect(buttons[1].keyEquivalent == "\u{1b}", "Escape doesn't cancel a confirmation")
        }
        return failures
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

        let defaults = freshDefaults()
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

        // Clear All that can't be saved keeps the words and says so; one that can says nothing.
        heard = []
        let locked = freshDirectory()
        let lockedState = AppState(defaults: freshDefaults(), learnedDirectory: locked)
        lockedState.learn("rows")
        try? FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: locked.path)
        let clearing = LearnedWordDraft()
        LearnedWordsSheet.clear(draft: clearing, in: lockedState)
        expect(lockedState.learnedWords == ["rows"], "a Clear All that couldn't be saved left \(lockedState.learnedWords)")
        expect(heard == [LearnedWordsCopy.notSaved], "a Clear All that couldn't be saved announced \(heard)")
        expect(clearing.problem == LearnedWordsCopy.notSaved, "a Clear All that couldn't be saved shows \(String(describing: clearing.problem))")
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: locked.path)
        heard = []
        LearnedWordsSheet.clear(draft: clearing, in: lockedState)
        expect(lockedState.learnedWords.isEmpty, "a Clear All that could be saved left \(lockedState.learnedWords)")
        expect(heard.isEmpty && clearing.problem == nil, "a Clear All that was saved announced \(heard), shows \(String(describing: clearing.problem))")

        heard = []
        // A refused Add beeps, once per click.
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
        expect(beeps == 0, "an Import refused for its content beeped \(beeps) time(s)")
        // A change that can't be saved beeps, as in Learned Words.
        let valid = directory.appendingPathComponent("valid.tsv")
        try? "xyz\txin chào\n".write(to: valid, atomically: true, encoding: .utf8)
        heard = []
        breakSaving(abbreviations)
        AbbreviationsSheet.remove("ab", from: state)
        expect(heard == [AbbreviationsCopy.message(.notSaved)], "an abbreviation that couldn't be removed announced \(heard)")
        expect(beeps == 1, "a Remove that couldn't be saved beeped \(beeps) time(s)")
        heard = []
        AbbreviationsSheet.restoreDefaults(to: state)
        expect(heard == [AbbreviationsCopy.message(.notSaved)], "defaults that couldn't be restored announced \(heard)")
        expect(beeps == 2, "a Restore Defaults that couldn't be saved beeped \(beeps - 1) time(s)")
        heard = []
        AbbreviationsSheet.importFile(valid, to: state)
        expect(heard == [AbbreviationsCopy.message(.notSaved)], "an import that couldn't be saved announced \(heard)")
        expect(beeps == 3, "an Import that couldn't be saved beeped \(beeps - 2) time(s)")
        return failures
    }
}
