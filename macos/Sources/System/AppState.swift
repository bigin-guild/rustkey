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

final class AppState: ObservableObject {
    @Published private(set) var mode: InputMode
    @Published private(set) var toneStyle: ToneStyle
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        mode = InputMode(rawValue: defaults.string(forKey: "rustkey.inputMode") ?? "") ?? .vietnamese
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

    func setMode(_ mode: InputMode) {
        self.mode = mode
        defaults.set(mode.rawValue, forKey: "rustkey.inputMode")
        vietkey_set_mode(mode == .english ? 1 : 0)
    }

    func setToneStyle(_ toneStyle: ToneStyle) {
        self.toneStyle = toneStyle
        defaults.set(toneStyle.rawValue, forKey: "rustkey.toneStyle")
        vietkey_set_tone_style(toneStyle == .old ? 0 : 1)
    }
}
