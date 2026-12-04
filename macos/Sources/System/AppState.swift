import Combine
import Foundation

enum InputMode: String {
    case vietnamese = "vi"
    case english = "en"
}

enum ToneStyle: String {
    case old
    case new
}

// The mode for the frontmost app: a remembered choice, else the built-in
// English default for terminals, IDEs and Adobe apps, else the default language.
struct AppModes {
    static let englishBundleIDs: Set<String> = [
        "com.apple.Terminal",
        "com.googlecode.iterm2",
        "dev.warp.Warp-Stable",
        "com.microsoft.VSCode",
        "com.sublimetext.4",
        "com.apple.dt.Xcode",
    ]

    static let englishBundlePrefixes = ["com.adobe.", "com.jetbrains.", "com.todesktop."]

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var defaultMode: InputMode {
        InputMode(rawValue: defaults.string(forKey: "rustkey.inputMode") ?? "") ?? .vietnamese
    }

    func mode(for bundleID: String?) -> InputMode {
        guard let bundleID else {
            return defaultMode
        }
        if let mode = storedModes[bundleID] {
            return mode
        }
        return Self.isEnglishDefault(bundleID) ? .english : defaultMode
    }

    func setMode(_ mode: InputMode, for bundleID: String?) {
        guard let bundleID else {
            setDefaultMode(mode)
            return
        }
        var modes = storedModes
        modes[bundleID] = mode
        defaults.set(modes.mapValues { $0.rawValue }, forKey: "rustkey.appModes")
    }

    func setDefaultMode(_ mode: InputMode) {
        defaults.set(mode.rawValue, forKey: "rustkey.inputMode")
    }

    static func isEnglishDefault(_ bundleID: String) -> Bool {
        englishBundleIDs.contains(bundleID)
            || englishBundlePrefixes.contains { bundleID.hasPrefix($0) }
    }

    private var storedModes: [String: InputMode] {
        let raw = defaults.dictionary(forKey: "rustkey.appModes") ?? [:]
        var modes: [String: InputMode] = [:]
        for (bundle, value) in raw {
            if let text = value as? String, let mode = InputMode(rawValue: text) {
                modes[bundle] = mode
            }
        }
        return modes
    }
}

final class AppState: ObservableObject {
    @Published private(set) var mode: InputMode
    @Published private(set) var defaultMode: InputMode
    @Published private(set) var toneStyle: ToneStyle
    private(set) var bundleID: String?
    private let defaults: UserDefaults
    private let modes: AppModes
    private let ownBundleID: String?

    init(defaults: UserDefaults = .standard, ownBundleID: String? = Bundle.main.bundleIdentifier) {
        self.defaults = defaults
        self.ownBundleID = ownBundleID
        modes = AppModes(defaults: defaults)
        defaultMode = modes.defaultMode
        bundleID = nil
        mode = modes.mode(for: nil)
        toneStyle = ToneStyle(rawValue: defaults.string(forKey: "rustkey.toneStyle") ?? "") ?? .old
        vietkey_set_mode(mode == .english ? 1 : 0)
        vietkey_set_tone_style(toneStyle == .old ? 0 : 1)
    }

    static func statusTitle(for mode: InputMode) -> String {
        mode == .english ? "EN" : "VI"
    }

    static func statusAccessibilityLabel(for mode: InputMode) -> String {
        mode == .english ? "Rustkey: English" : "Rustkey: Vietnamese"
    }

    var statusTitle: String {
        Self.statusTitle(for: mode)
    }

    var statusAccessibilityLabel: String {
        Self.statusAccessibilityLabel(for: mode)
    }

    func frontmostChanged(bundleID: String?) {
        // Our own Settings window and menus never decide the typing mode.
        if let bundleID, bundleID == ownBundleID {
            return
        }
        self.bundleID = bundleID
        apply(modes.mode(for: bundleID))
    }

    func setMode(_ mode: InputMode) {
        modes.setMode(mode, for: bundleID)
        if bundleID == nil {
            defaultMode = mode
        }
        apply(mode)
    }

    func toggleMode() {
        setMode(mode == .english ? .vietnamese : .english)
    }

    func setDefaultMode(_ mode: InputMode) {
        modes.setDefaultMode(mode)
        defaultMode = mode
        let effective = modes.mode(for: bundleID)
        if effective != self.mode {
            apply(effective)
        }
    }

    func setToneStyle(_ toneStyle: ToneStyle) {
        self.toneStyle = toneStyle
        defaults.set(toneStyle.rawValue, forKey: "rustkey.toneStyle")
        vietkey_set_tone_style(toneStyle == .old ? 0 : 1)
    }

    private func apply(_ mode: InputMode) {
        self.mode = mode
        vietkey_set_mode(mode == .english ? 1 : 0)
    }
}
