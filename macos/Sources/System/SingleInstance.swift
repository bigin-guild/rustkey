import Foundation

/// Two copies would each tap the keyboard and pass the other's injected keys.
enum SingleInstance {
    /// Posted by a second copy so the running copy shows Settings.
    static let showSettings = Notification.Name("dev.rustkey.app.showSettings")

    struct Copy {
        var pid: pid_t
        var launched: Date?
        var terminated: Bool
    }

    /// True when `copy` should quit for `other`: the older live copy stays,
    /// so two copies started together never both quit.
    static func yields(_ copy: Copy, to other: Copy) -> Bool {
        guard !other.terminated, other.pid != copy.pid else {
            return false
        }
        if let mine = copy.launched, let theirs = other.launched, mine != theirs {
            return theirs < mine
        }
        return other.pid < copy.pid
    }

    static func other(bundleID: String?, ownPID: pid_t, running: [(bundleID: String?, pid: pid_t)]) -> pid_t? {
        guard let bundleID else {
            return nil
        }
        return running.first { $0.bundleID == bundleID && $0.pid != ownPID }?.pid
    }
}
