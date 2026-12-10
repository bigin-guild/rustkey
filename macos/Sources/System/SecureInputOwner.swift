import AppKit
import IOKit

/// Names the process holding Secure Input, which `IsSecureEventInputEnabled()` doesn't say.
enum SecureInputOwner {
    static let loginWindow = "loginwindow"

    // macOS records the responsible app here (a terminal for a command run in it), and only
    // while some process holds Secure Input.
    static func pid(inConsoleUsers users: [[String: Any]]) -> pid_t? {
        for user in users where (user["kCGSSessionOnConsoleKey"] as? Bool) == true {
            if let number = user["kCGSSessionSecureInputPID"] as? NSNumber, number.int32Value > 0 {
                return number.int32Value
            }
        }
        return nil
    }

    static func currentPID() -> pid_t? {
        let root = IORegistryGetRootEntry(kIOMainPortDefault)
        defer { IOObjectRelease(root) }
        guard let property = IORegistryEntryCreateCFProperty(root, "IOConsoleUsers" as CFString, kCFAllocatorDefault, 0),
              let users = property.takeRetainedValue() as? [[String: Any]] else {
            return nil
        }
        return pid(inConsoleUsers: users)
    }

    // A stuck login window can't be quit, so it gets a name the notice recognizes.
    static func name(appName: String?, bundleID: String?, processName: String?) -> String? {
        if bundleID == "com.apple.loginwindow" || processName == loginWindow {
            return loginWindow
        }
        if let appName, !appName.isEmpty {
            return appName
        }
        if let processName, !processName.isEmpty {
            return processName
        }
        return nil
    }

    static func name(pid: pid_t) -> String? {
        let app = NSRunningApplication(processIdentifier: pid)
        var buffer = [CChar](repeating: 0, count: 2 * Int(MAXCOMLEN) + 1)
        let length = proc_name(pid, &buffer, UInt32(buffer.count))
        return name(
            appName: app?.localizedName,
            bundleID: app?.bundleIdentifier,
            processName: length > 0 ? String(cString: buffer) : nil
        )
    }

    static func current() -> String? {
        currentPID().flatMap { name(pid: $0) }
    }
}
