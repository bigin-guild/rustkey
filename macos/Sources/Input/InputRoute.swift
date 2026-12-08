/// Which path transforms a key: Rustkey's event tap, its input method, or neither.
enum InputRoute: Equatable {
    case tap
    case inputMethod
    case off

    static let inputMethodBundleID = "dev.rustkey.inputmethod"

    /// Chromium browsers whose fields replace a range atomically through `insertText`;
    /// Electron apps don't (their terminals ignore the range), so they stay on the tap.
    private static let browsers: Set<String> = ["com.google.chrome", "com.coccoc.coccoc", "com.microsoft.edgemac"]

    static func isBrowser(_ bundleID: String?) -> Bool {
        guard let id = bundleID?.lowercased() else {
            return false
        }
        return browsers.contains(id)
    }

    /// `adopted`: Rustkey's input source is enabled and the user has picked it once,
    /// which makes it the switch that turns Rustkey on and off.
    static func decide(
        adopted: Bool,
        rustkeySelected: Bool,
        vietnamese: Bool,
        secure: Bool,
        bundleID: String?
    ) -> InputRoute {
        guard adopted else {
            return .tap
        }
        guard rustkeySelected else {
            return .off
        }
        return vietnamese && !secure && isBrowser(bundleID) ? .inputMethod : .tap
    }
}
