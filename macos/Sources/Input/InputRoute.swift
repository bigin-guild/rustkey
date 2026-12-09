import Foundation

/// Which path transforms a key: Rustkey's event tap, or its input method.
enum InputRoute: Equatable {
    case tap
    case inputMethod

    static let inputMethodBundleID = "dev.rustkey.inputmethod.Rustkey"
    /// The versions compared: the release version, which `make release` checks is new; the build number may repeat.
    static let versionKey = "CFBundleShortVersionString"

    /// Apps where the input method types better than the tap: Chromium browsers replace a
    /// range atomically through `insertText`. Electron apps don't (their terminals ignore the
    /// range), so they stay on the tap. An app joins only after a check by hand.
    private static let browsers: Set<String> = ["com.google.chrome", "com.coccoc.coccoc", "com.microsoft.edgemac"]

    static func isBrowser(_ bundleID: String?) -> Bool {
        guard let id = bundleID?.lowercased() else {
            return false
        }
        return browsers.contains(id)
    }

    /// The input method types only while its source is selected; with any other source
    /// Rustkey's tap types everywhere, as it always has.
    static func decide(rustkeySelected: Bool, vietnamese: Bool, secure: Bool, bundleID: String?) -> InputRoute {
        rustkeySelected && vietnamese && !secure && isBrowser(bundleID) ? .inputMethod : .tap
    }

    /// Rustkey 0.4.7 and older don't leave browser keys to the input method, so beside them
    /// it types nothing; with no Rustkey running it types alone.
    static func rustkeyCompatible(ownVersion: String?, runningVersions: [String]) -> Bool {
        guard let ownVersion else {
            return true
        }
        return runningVersions.allSatisfy {
            !$0.isEmpty && $0.compare(ownVersion, options: .numeric) != .orderedAscending
        }
    }
}
