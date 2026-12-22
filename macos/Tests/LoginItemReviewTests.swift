import AppKit
import SwiftUI

final class ScriptedLoginItem {
    var status: LoginItemStatus = .off
    var statusAfterRegister: LoginItemStatus = .enabled
    var refuseRegister = false
    var refuseUnregister = false
    var registers = 0

    struct Refused: Error {}

    var item: LoginItem {
        LoginItem(
            status: { self.status },
            register: {
                if self.refuseRegister {
                    throw Refused()
                }
                self.registers += 1
                self.status = self.statusAfterRegister
            },
            unregister: {
                if self.refuseUnregister {
                    throw Refused()
                }
                self.status = .off
            }
        )
    }
}

@main
struct LoginItemReviewTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func freshDefaults() -> UserDefaults {
        let name = "dev.rustkey.login-review-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    static let installed = URL(fileURLWithPath: "/Applications/Rustkey.app")
    static let elsewhere = URL(fileURLWithPath: "/Volumes/Rustkey/Rustkey.app")

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        vietkey_init(0)
        approvalPendingShowsAsOff()
        aFailedFirstRegistrationIsNotRetried()
        theToggleNeverRegistersAnUninstalledCopy()
        aRefusedRemovalIsExplained()
        aSystemChangeClearsAStaleRefusal()
        theWindowRefitsAndRefreshes()
        aRefusedFirstRegistrationSaysWhy()
        theFooterNamesWhatTheUserAskedFor()
        anUninstalledCopyCannotTurnItOn()
        theFooterShowsOnlyWhenTheUserMustAct()
        if failures > 0 {
            exit(1)
        }
        print("login item review tests: all cases pass")
    }

    // macOS reports a login item the user switched off in System Settings as
    // awaiting approval: Rustkey must not claim it opens at login.
    static func approvalPendingShowsAsOff() {
        expect(LoginItemCopy.isOn(.enabled), "enabled should show on")
        expect(!LoginItemCopy.isOn(.needsApproval), "awaiting approval should show off")
        expect(!LoginItemCopy.isOn(.off), "off should show off")
    }

    static func aFailedFirstRegistrationIsNotRetried() {
        let defaults = freshDefaults()
        let fake = ScriptedLoginItem()
        fake.refuseRegister = true
        _ = AppState(defaults: defaults, loginItem: fake.item, appURL: installed)
        fake.refuseRegister = false
        _ = AppState(defaults: defaults, loginItem: fake.item, appURL: installed)
        expect(fake.registers == 0, "a launch after a refused first registration registered again")

        let already = ScriptedLoginItem()
        already.status = .enabled
        let alreadyDefaults = freshDefaults()
        _ = AppState(defaults: alreadyDefaults, loginItem: already.item, appURL: elsewhere)
        already.status = .off
        _ = AppState(defaults: alreadyDefaults, loginItem: already.item, appURL: installed)
        expect(already.registers == 0, "an item already listed at first launch was offered again after its removal")
    }

    static func theToggleNeverRegistersAnUninstalledCopy() {
        let defaults = freshDefaults()
        let fake = ScriptedLoginItem()
        let state = AppState(defaults: defaults, loginItem: fake.item, appURL: elsewhere)
        expect(!state.loginItemInstalled, "a DMG copy reads as installed")
        state.setLaunchAtLogin(true)
        expect(fake.registers == 0, "the toggle registered a copy outside Applications")
        let copy = LoginItemCopy.footer(status: .off, failure: nil, installed: false) ?? ""
        expect(copy.contains("Applications"), "an uninstalled copy's footer does not say to move it: \(copy)")
        _ = AppState(defaults: defaults, loginItem: fake.item, appURL: installed)
        expect(fake.registers == 1, "the first launch from Applications did not register after a DMG run")
    }

    static func aRefusedRemovalIsExplained() {
        let fake = ScriptedLoginItem()
        let state = AppState(defaults: freshDefaults(), loginItem: fake.item, appURL: installed)
        fake.refuseUnregister = true
        state.setLaunchAtLogin(false)
        expect(state.launchAtLogin == .enabled, "a refused removal shows \(state.launchAtLogin)")
        expect(state.loginItemFailure != nil, "a refused removal gave no reason")
        let copy = LoginItemCopy.footer(status: state.launchAtLogin, failure: state.loginItemFailure, installed: true) ?? ""
        expect(copy.contains("remove"), "a refused removal's footer: \(copy)")
        let added = LoginItemCopy.footer(status: .off, failure: .add, installed: true) ?? ""
        expect(added.contains("didn't add"), "a refused registration's footer: \(added)")
    }

    static func aSystemChangeClearsAStaleRefusal() {
        let fake = ScriptedLoginItem()
        fake.refuseRegister = true
        let state = AppState(defaults: freshDefaults(), loginItem: fake.item, appURL: installed)
        state.setLaunchAtLogin(true)
        expect(state.loginItemFailure != nil, "the refusal was not recorded")
        state.refreshLoginItem()
        expect(state.loginItemFailure != nil, "a refresh with no change dropped the refusal")
        fake.status = .enabled
        state.refreshLoginItem()
        expect(state.loginItemFailure == nil, "the refusal note outlived the user's fix in System Settings")
    }

    static func theWindowRefitsAndRefreshes() {
        let fake = ScriptedLoginItem()
        fake.statusAfterRegister = .needsApproval
        let state = AppState(defaults: freshDefaults(), loginItem: fake.item, appURL: installed)
        fake.status = .off
        state.refreshLoginItem()
        let controller = SettingsWindowController(state: state)
        guard let window = controller.window,
              let tabs = window.contentViewController as? NSTabViewController,
              let general = SettingsTab.allCases.firstIndex(of: .general),
              let pane = tabs.tabViewItems[general].viewController?.view else {
            expect(false, "no Settings window")
            return
        }
        controller.select(.general)
        settle()
        let before = window.contentLayoutRect.height

        state.setLaunchAtLogin(true)
        settle()
        pane.layoutSubtreeIfNeeded()
        let after = window.contentLayoutRect.height
        expect(after > before, "the window did not grow for the approval button: \(before) → \(after)")
        expect(abs(after - pane.fittingSize.height) < 1, "window \(after) vs pane \(pane.fittingSize.height)")

        fake.status = .enabled
        NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: window)
        settle()
        expect(state.launchAtLogin == .enabled, "returning to Settings did not re-read the status: \(state.launchAtLogin)")
    }

    static func aRefusedFirstRegistrationSaysWhy() {
        let fake = ScriptedLoginItem()
        fake.refuseRegister = true
        let state = AppState(defaults: freshDefaults(), loginItem: fake.item, appURL: installed)
        expect(state.loginItemFailure == .add, "a refused first registration gave no reason: \(String(describing: state.loginItemFailure))")
    }

    // Turning on an item the user switched off can be refused while macOS
    // still reports it awaiting approval.
    static func theFooterNamesWhatTheUserAskedFor() {
        let fake = ScriptedLoginItem()
        let defaults = freshDefaults()
        defaults.set(true, forKey: "rustkey.loginItemOffered")
        fake.status = .needsApproval
        let state = AppState(defaults: defaults, loginItem: fake.item, appURL: installed)
        fake.refuseRegister = true
        state.setLaunchAtLogin(true)
        let copy = LoginItemCopy.footer(status: state.launchAtLogin, failure: state.loginItemFailure, installed: true) ?? ""
        expect(copy.contains("didn't add"), "a refused turn-on awaiting approval says: \(copy)")
    }

    static func anUninstalledCopyCannotTurnItOn() {
        expect(!LoginItemCopy.canToggle(status: .needsApproval, installed: false), "an uninstalled copy awaiting approval can be turned on")
        expect(!LoginItemCopy.canToggle(status: .off, installed: false), "an uninstalled copy can be turned on")
        expect(LoginItemCopy.canToggle(status: .enabled, installed: false), "an uninstalled copy cannot turn its item off")
        expect(LoginItemCopy.canToggle(status: .needsApproval, installed: true), "an installed copy cannot turn it on")
        let copy = LoginItemCopy.footer(status: .needsApproval, failure: nil, installed: false) ?? ""
        expect(copy.contains("Applications"), "an uninstalled copy awaiting approval does not say to move it: \(copy)")
    }

    // General is short: the startup line shows only when the user has something to do.
    static func theFooterShowsOnlyWhenTheUserMustAct() {
        expect(LoginItemCopy.footer(status: .enabled, failure: nil, installed: true) == nil, "an enabled item shows a footer")
        expect(LoginItemCopy.footer(status: .off, failure: nil, installed: true) == nil, "an installed copy that is off shows a footer")
        expect(LoginItemCopy.footer(status: .needsApproval, failure: nil, installed: true) != nil, "an item awaiting approval shows no footer")
        expect(LoginItemCopy.footer(status: .off, failure: .add, installed: true) != nil, "a refused registration shows no footer")
        expect(LoginItemCopy.footer(status: .enabled, failure: .remove, installed: true) != nil, "a refused removal shows no footer")
        expect(LoginItemCopy.footer(status: .off, failure: nil, installed: false) != nil, "an uninstalled copy shows no footer")
    }

    static func settle() {
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
    }
}
