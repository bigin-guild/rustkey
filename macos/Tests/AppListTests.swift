import AppKit
import SwiftUI

@main
@MainActor
struct AppListTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func main() {
        listsRememberedApps()
        changesAnAppsLanguage()
        forgetsAnApp()
        forgetsAllApps()
        menuChoiceReachesTheList()
        summaryCopy()
        escapeClosesTheSheet()
        sheetFindsTheSettingsWindow()
        namesAreLookedUpOnce()
        learnedWordsSheet()
        if failures > 0 {
            exit(1)
        }
        print("app list tests: all cases pass")
    }

    static func freshState() -> AppState {
        vietkey_init(0)
        let name = "dev.rustkey.app-list-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return AppState(defaults: defaults, ownBundleID: "dev.rustkey.app")
    }

    // `aa` becomes `â` only in Vietnamese; one letter passes through in both modes.
    static func engineTypesVietnamese() -> Bool {
        vietkey_reset()
        _ = vietkey_process_key(0, 0, 0)
        let second = vietkey_process_key(0, 0, 0).action
        vietkey_reset()
        return second != VIETKEY_PASS_THROUGH
    }

    static func remember(_ state: AppState, _ bundleID: String, _ mode: InputMode) {
        state.frontmostChanged(bundleID: bundleID)
        state.setMode(mode)
    }

    static func listsRememberedApps() {
        let state = freshState()
        remember(state, "com.google.Chrome", .english)
        remember(state, "com.apple.Notes", .vietnamese)
        let apps = state.rememberedApps
        expect(apps.count == 2, "remembered apps: \(apps)")
        expect(apps.contains(RememberedApp(bundleID: "com.google.Chrome", mode: .english)), "Chrome missing: \(apps)")
        expect(apps.contains(RememberedApp(bundleID: "com.apple.Notes", mode: .vietnamese)), "Notes missing: \(apps)")

        let names = ["com.google.Chrome": "Google Chrome", "com.apple.Notes": "Notes"]
        let rows = RememberedAppsCopy.rows(apps + [RememberedApp(bundleID: "com.example.Gone", mode: .english)]) { names[$0] }
        expect(rows.map(\.title) == ["com.example.Gone", "Google Chrome", "Notes"], "row order: \(rows.map(\.title))")
    }

    static func changesAnAppsLanguage() {
        let state = freshState()
        remember(state, "com.google.Chrome", .vietnamese)
        state.frontmostChanged(bundleID: "com.apple.TextEdit")
        state.setMode(.english, forApp: "com.google.Chrome")
        expect(state.rememberedApps.contains(RememberedApp(bundleID: "com.google.Chrome", mode: .english)), "Chrome not changed: \(state.rememberedApps)")
        expect(state.mode == .vietnamese, "changing another app changed the frontmost mode")

        // The app in front takes the new language at once.
        state.setMode(.english, forApp: "com.apple.TextEdit")
        expect(state.mode == .english, "the frontmost app kept its old mode")
        expect(!engineTypesVietnamese(), "the engine stayed in Vietnamese")
    }

    static func forgetsAnApp() {
        let state = freshState()
        remember(state, "com.apple.Terminal", .vietnamese)
        remember(state, "com.apple.TextEdit", .english)
        state.forgetApp("com.apple.TextEdit")
        expect(!state.rememberedApps.contains { $0.bundleID == "com.apple.TextEdit" }, "TextEdit still listed")
        expect(state.mode == .vietnamese, "the frontmost app did not return to the default language")
        expect(engineTypesVietnamese(), "the engine stayed in English")

        state.forgetApp("com.apple.Terminal")
        state.frontmostChanged(bundleID: "com.apple.Terminal")
        expect(state.mode == .english, "a forgotten Terminal did not return to English")
    }

    static func forgetsAllApps() {
        let state = freshState()
        state.setDefaultMode(.english)
        remember(state, "com.google.Chrome", .vietnamese)
        remember(state, "com.apple.Notes", .vietnamese)
        state.forgetAllApps()
        expect(state.rememberedApps.isEmpty, "apps left: \(state.rememberedApps)")
        expect(state.defaultMode == .english, "Forget All changed the default language")
        expect(state.mode == .english, "the frontmost app kept a forgotten mode")
    }

    static func menuChoiceReachesTheList() {
        let state = freshState()
        state.frontmostChanged(bundleID: "com.apple.Notes")
        state.toggleMode()
        expect(state.rememberedApps == [RememberedApp(bundleID: "com.apple.Notes", mode: .english)], "after the shortcut: \(state.rememberedApps)")
    }

    static func escapeClosesTheSheet() {
        var closed = 0
        let sheet = RememberedAppsSheet.makeWindow(state: freshState()) { closed += 1 }
        sheet.cancelOperation(nil)
        expect(closed == 1, "Escape did not close the sheet")
    }

    static func learnedWordsSheet() {
        var closed = 0
        let sheet = LearnedWordsSheet.makeWindow(state: freshState()) { closed += 1 }
        expect(sheet.contentViewController is NSHostingController<LearnedWordsSheet>, "the sheet does not show the learned words")
        sheet.cancelOperation(nil)
        expect(closed == 1, "Escape did not close the learned words sheet")
    }

    static func sheetFindsTheSettingsWindow() {
        _ = NSApplication.shared
        let other = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: true)
        let settings = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: true)
        settings.contentViewController = NSTabViewController()
        let found = RememberedAppsSheet.settingsWindow(key: nil, windows: [other, settings])
        expect(found === settings, "with no key window the sheet had no Settings window to attach to")
        expect(RememberedAppsSheet.settingsWindow(key: other, windows: [other, settings]) === settings, "the sheet attached to another key window")
    }

    static func namesAreLookedUpOnce() {
        var lookups = 0
        let names = AppNames { bundleID in
            lookups += 1
            return bundleID == "com.google.Chrome" ? "Google Chrome" : nil
        }
        let apps = [RememberedApp(bundleID: "com.google.Chrome", mode: .english), RememberedApp(bundleID: "com.example.Gone", mode: .english)]
        _ = RememberedAppsCopy.rows(apps, name: names.name)
        let rows = RememberedAppsCopy.rows(apps, name: names.name)
        expect(lookups == 2, "names looked up \(lookups) times for two apps over two redraws")
        expect(rows.map(\.title) == ["com.example.Gone", "Google Chrome"], "cached rows: \(rows.map(\.title))")
    }

    static func summaryCopy() {
        expect(RememberedAppsCopy.summary(count: 0) == "None", "zero: \(RememberedAppsCopy.summary(count: 0))")
        expect(RememberedAppsCopy.summary(count: 1) == "1 app", "one: \(RememberedAppsCopy.summary(count: 1))")
        expect(RememberedAppsCopy.summary(count: 3) == "3 apps", "three: \(RememberedAppsCopy.summary(count: 3))")
        expect(!RememberedAppsCopy.canEdit(count: 0), "Edit… enabled with no apps")
        expect(RememberedAppsCopy.canEdit(count: 2), "Edit… disabled with apps")
    }
}
