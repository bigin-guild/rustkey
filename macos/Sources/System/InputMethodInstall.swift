import AppKit
import Carbon

/// Puts the input method Rustkey.app carries where macOS looks for input methods.
enum InputMethodInstall {
    static let bundleID = InputRoute.inputMethodBundleID
    static let bundleName = "RustkeyInputMethod.app"

    enum Action: Equatable {
        case copied
        case kept
        /// Another bundle has the name; it is the user's, never replaced.
        case leftAlone
        case failed
    }

    static var userFolder: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Input Methods", isDirectory: true)
    }

    static var bundled: URL {
        Bundle.main.bundleURL.appendingPathComponent("Contents/Library/Input Methods/\(bundleName)")
    }

    /// Copies `bundled` into `folder` when it is missing there, older, or the same version
    /// with other contents (a rebuilt or damaged copy).
    static func install(bundled: URL, into folder: URL) -> Action {
        let target = folder.appendingPathComponent(bundleName)
        guard let ours = info(bundled) else {
            return .failed
        }
        if FileManager.default.fileExists(atPath: target.path) {
            guard let installed = info(target), installed.id == bundleID else {
                return .leftAlone
            }
            switch installed.version.compare(ours.version, options: .numeric) {
            case .orderedDescending:
                return .kept
            case .orderedSame where FileManager.default.contentsEqual(atPath: target.path, andPath: bundled.path):
                return .kept
            default:
                break
            }
        }
        // Copied beside the old one, then swapped in: a failure leaves the old bundle whole and
        // removes the partial copy.
        let staged = folder.appendingPathComponent(".\(bundleName).\(UUID().uuidString)")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: bundled, to: staged)
            if FileManager.default.fileExists(atPath: target.path) {
                _ = try FileManager.default.replaceItemAt(target, withItemAt: staged)
            } else {
                try FileManager.default.moveItem(at: staged, to: target)
            }
            return .copied
        } catch {
            try? FileManager.default.removeItem(at: staged)
            return .failed
        }
    }

    /// Makes the source known to macOS, and adds it to the input menu once ever: a user who
    /// removes it later keeps it removed. It is never selected for the user.
    static func register(_ url: URL, defaults: UserDefaults = .standard) {
        TISRegisterInputSource(url as CFURL)
        guard !defaults.bool(forKey: "rustkey.inputSourceOffered") else {
            return
        }
        let filter = [kTISPropertyBundleID as String: bundleID] as CFDictionary
        let sources = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource] ?? []
        guard !sources.isEmpty else {
            return
        }
        for source in sources {
            TISEnableInputSource(source)
        }
        defaults.set(true, forKey: "rustkey.inputSourceOffered")
    }

    /// Whether there is nothing left for the user to add. Enabling it from code doesn't take
    /// (knowledge/gotchas/input-method-bundle-id.md), so the flag shows what the user did.
    static func isAdded() -> Bool {
        let filter = [kTISPropertyBundleID as String: bundleID] as CFDictionary
        let sources = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource] ?? []
        return isAdded(enabled: sources.map { source in
            guard let value = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsEnabled) else {
                return false
            }
            return CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(value).takeUnretainedValue())
        })
    }

    /// With no source listed (a failed install, someone else's bundle) the steps can't work, so there is nothing to offer.
    static func isAdded(enabled: [Bool]) -> Bool {
        enabled.isEmpty || enabled.contains(true)
    }

    /// An older copy may still be running; macOS starts the new one on the next key.
    static func stopRunningCopy() {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) {
            app.terminate()
        }
    }

    private static func info(_ bundle: URL) -> (id: String, version: String)? {
        // Read from disk: `Bundle(url:)` caches, and the file may just have been replaced.
        guard let plist = NSDictionary(contentsOf: bundle.appendingPathComponent("Contents/Info.plist")),
              let id = plist["CFBundleIdentifier"] as? String,
              let version = plist[InputRoute.versionKey] as? String else {
            return nil
        }
        return (id, version)
    }
}
