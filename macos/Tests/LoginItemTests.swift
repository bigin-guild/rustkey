import Foundation

final class FakeLoginItem {
    var status: LoginItemStatus = .off
    var statusAfterRegister: LoginItemStatus = .enabled
    var refuse = false
    var registers = 0
    var unregisters = 0

    struct Refused: Error {}

    var item: LoginItem {
        LoginItem(
            status: { self.status },
            register: {
                if self.refuse {
                    throw Refused()
                }
                self.registers += 1
                self.status = self.statusAfterRegister
            },
            unregister: {
                self.unregisters += 1
                self.status = .off
            }
        )
    }
}

@main
struct LoginItemTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func main() {
        vietkey_init(0)
        firstLaunchFromApplicationsRegisters()
        firstLaunchElsewhereDoesNotRegister()
        aTurnedOffItemStaysOff()
        theToggleRegistersAndShowsTheSystemStatus()
        aRefusedRegistrationStaysOffWithAReason()
        refreshReadsTheCurrentStatus()
        if failures > 0 {
            exit(1)
        }
        print("login item tests: all cases pass")
    }

    static func freshDefaults() -> UserDefaults {
        let name = "dev.rustkey.login-item-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    static func launch(_ fake: FakeLoginItem, from path: String, defaults: UserDefaults = freshDefaults()) -> AppState {
        AppState(defaults: defaults, loginItem: fake.item, appURL: URL(fileURLWithPath: path))
    }

    // An installed copy whose one automatic registration was already tried.
    static func laterLaunch(_ fake: FakeLoginItem) -> AppState {
        let defaults = freshDefaults()
        defaults.set(true, forKey: "rustkey.loginItemOffered")
        return launch(fake, from: "/Applications/Rustkey.app", defaults: defaults)
    }

    static func firstLaunchFromApplicationsRegisters() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        for path in ["/Applications/Rustkey.app", "\(home)/Applications/Rustkey.app"] {
            let fake = FakeLoginItem()
            let state = launch(fake, from: path)
            expect(fake.registers == 1, "first launch from \(path) registered \(fake.registers) times")
            expect(state.launchAtLogin == .enabled, "first launch from \(path) shows \(state.launchAtLogin)")
        }
    }

    static func firstLaunchElsewhereDoesNotRegister() {
        let paths = [
            "/Volumes/Rustkey/Rustkey.app",
            "/Users/someone/github/rustkey/Rustkey.app",
            "/private/var/folders/xy/T/AppTranslocation/ABC/d/Rustkey.app",
            "/Applications.backup/Rustkey.app",
        ]
        for path in paths {
            let fake = FakeLoginItem()
            let state = launch(fake, from: path)
            expect(fake.registers == 0, "first launch from \(path) registered")
            expect(state.launchAtLogin == .off, "first launch from \(path) shows \(state.launchAtLogin)")
        }
    }

    static func aTurnedOffItemStaysOff() {
        let defaults = freshDefaults()
        let fake = FakeLoginItem()
        let first = launch(fake, from: "/Applications/Rustkey.app", defaults: defaults)
        first.setLaunchAtLogin(false)
        expect(fake.unregisters == 1, "turning it off unregistered \(fake.unregisters) times")
        let second = launch(fake, from: "/Applications/Rustkey.app", defaults: defaults)
        expect(fake.registers == 1, "a later launch registered again: \(fake.registers)")
        expect(second.launchAtLogin == .off, "a later launch shows \(second.launchAtLogin)")

        // Removed in System Settings instead of the toggle.
        let removedDefaults = freshDefaults()
        let removed = FakeLoginItem()
        _ = launch(removed, from: "/Applications/Rustkey.app", defaults: removedDefaults)
        removed.status = .off
        _ = launch(removed, from: "/Applications/Rustkey.app", defaults: removedDefaults)
        expect(removed.registers == 1, "a login item removed in System Settings came back")
    }

    static func theToggleRegistersAndShowsTheSystemStatus() {
        let fake = FakeLoginItem()
        let state = laterLaunch(fake)
        state.setLaunchAtLogin(true)
        expect(fake.registers == 1, "turning it on registered \(fake.registers) times")
        expect(state.launchAtLogin == .enabled, "after turning it on: \(state.launchAtLogin)")
        state.setLaunchAtLogin(false)
        expect(fake.unregisters == 1, "turning it off unregistered \(fake.unregisters) times")
        expect(state.launchAtLogin == .off, "after turning it off: \(state.launchAtLogin)")

        let approval = FakeLoginItem()
        approval.statusAfterRegister = .needsApproval
        let pending = laterLaunch(approval)
        pending.setLaunchAtLogin(true)
        expect(pending.launchAtLogin == .needsApproval, "a registration awaiting approval shows \(pending.launchAtLogin)")
    }

    static func aRefusedRegistrationStaysOffWithAReason() {
        let fake = FakeLoginItem()
        fake.refuse = true
        let state = laterLaunch(fake)
        state.setLaunchAtLogin(true)
        expect(state.launchAtLogin == .off, "a refused registration shows \(state.launchAtLogin)")
        expect(state.loginItemFailure != nil, "a refused registration gave no reason")
        fake.refuse = false
        state.setLaunchAtLogin(true)
        expect(state.launchAtLogin == .enabled, "a retried registration shows \(state.launchAtLogin)")
        expect(state.loginItemFailure == nil, "a successful retry kept the failure note")
    }

    static func refreshReadsTheCurrentStatus() {
        let fake = FakeLoginItem()
        let state = launch(fake, from: "/Applications/Rustkey.app")
        fake.status = .off
        state.refreshLoginItem()
        expect(state.launchAtLogin == .off, "after removal in System Settings: \(state.launchAtLogin)")
        fake.status = .needsApproval
        state.refreshLoginItem()
        expect(state.launchAtLogin == .needsApproval, "awaiting approval: \(state.launchAtLogin)")
    }
}
