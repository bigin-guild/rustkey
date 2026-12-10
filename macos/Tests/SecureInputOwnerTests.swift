import Carbon
import Foundation

@main
struct SecureInputOwnerTests {
    static func main() {
        var failures = 0
        failures += consoleUsersFailures()
        failures += namingFailures()
        failures += liveFailures()
        if failures > 0 {
            exit(1)
        }
        print("secure input owner tests: all cases pass")
    }

    static func check(_ ok: Bool, _ message: String) -> Int {
        if ok {
            return 0
        }
        print("FAIL \(message)")
        return 1
    }

    // AC-004
    static func consoleUsersFailures() -> Int {
        var failures = 0
        let onConsole: [String: Any] = ["kCGSSessionOnConsoleKey": true, "kCGSSessionSecureInputPID": 1435]
        failures += check(SecureInputOwner.pid(inConsoleUsers: [onConsole]) == 1435, "the on-console holder was not read")
        failures += check(
            SecureInputOwner.pid(inConsoleUsers: [["kCGSSessionOnConsoleKey": true]]) == nil,
            "a session without the key gave a PID"
        )
        let offConsole: [String: Any] = ["kCGSSessionOnConsoleKey": false, "kCGSSessionSecureInputPID": 99]
        failures += check(
            SecureInputOwner.pid(inConsoleUsers: [offConsole]) == nil,
            "another user's session gave a PID"
        )
        failures += check(
            SecureInputOwner.pid(inConsoleUsers: [offConsole, onConsole]) == 1435,
            "the on-console session was not the one read"
        )
        failures += check(
            SecureInputOwner.pid(inConsoleUsers: [["kCGSSessionOnConsoleKey": true, "kCGSSessionSecureInputPID": "12"]]) == nil,
            "a non-numeric PID was read"
        )
        failures += check(
            SecureInputOwner.pid(inConsoleUsers: [["kCGSSessionOnConsoleKey": true, "kCGSSessionSecureInputPID": 0]]) == nil,
            "PID 0 was read"
        )
        failures += check(SecureInputOwner.pid(inConsoleUsers: []) == nil, "no session gave a PID")
        return failures
    }

    // AC-006
    static func namingFailures() -> Int {
        var failures = 0
        failures += check(
            SecureInputOwner.name(appName: "iTerm2", bundleID: "com.googlecode.iterm2", processName: "iTerm2") == "iTerm2",
            "the app's name was not used"
        )
        failures += check(
            SecureInputOwner.name(appName: nil, bundleID: nil, processName: "keepassxc") == "keepassxc",
            "the process name was not the fallback"
        )
        failures += check(
            SecureInputOwner.name(appName: "Login Window", bundleID: "com.apple.loginwindow", processName: "loginwindow") == "loginwindow",
            "the login window bundle was not named loginwindow"
        )
        failures += check(
            SecureInputOwner.name(appName: nil, bundleID: nil, processName: "loginwindow") == "loginwindow",
            "the loginwindow process was not named loginwindow"
        )
        failures += check(
            SecureInputOwner.name(appName: nil, bundleID: nil, processName: nil) == nil,
            "a process with no name was named"
        )
        failures += check(
            SecureInputOwner.name(appName: "", bundleID: nil, processName: "") == nil,
            "an empty name was used"
        )
        return failures
    }

    // AC-005: macOS records the responsible app (the terminal running this test), so
    // the PID is checked to be a running, named process rather than this one.
    static func liveFailures() -> Int {
        var failures = 0
        guard EnableSecureEventInput() == noErr else {
            return check(false, "Secure Input could not be enabled")
        }
        defer { _ = DisableSecureEventInput() }
        var pid: pid_t?
        let deadline = Date().addingTimeInterval(2)
        while pid == nil, Date() < deadline {
            pid = SecureInputOwner.currentPID()
            if pid == nil {
                Thread.sleep(forTimeInterval: 0.05)
            }
        }
        guard let pid else {
            return check(false, "no holder was read while this process held Secure Input")
        }
        failures += check(kill(pid, 0) == 0, "the holder \(pid) is not a running process")
        failures += check(SecureInputOwner.name(pid: pid) != nil, "the holder \(pid) has no name")
        failures += check(SecureInputOwner.current() != nil, "the live lookup gave no name")
        return failures
    }
}
