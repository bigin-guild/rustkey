import Foundation

/// Rustkey's settings as its input method reads them: Rustkey's defaults domain and
/// Application Support files are the one source of truth, and only Rustkey writes them.
enum SharedSettings {
    static let domain = "dev.rustkey.app"
    /// Rustkey changed a setting, the mode, a learned word or an abbreviation.
    static let settingsChanged = Notification.Name("dev.rustkey.settingsChanged")
    /// The input method learned a word into the shared file.
    static let learnedWordsChanged = Notification.Name("dev.rustkey.learnedWordsChanged")
    static let currentModeKey = "rustkey.currentMode"

    /// Carries no text: anything in the session can read a distributed notification.
    static func post(_ name: Notification.Name) {
        DistributedNotificationCenter.default().postNotificationName(name, object: nil, userInfo: nil, deliverImmediately: true)
    }

    /// Applies Rustkey's settings to this process's engine and returns the learned words it loaded.
    static func load(defaults: UserDefaults, directory: URL?) -> LearnedWords {
        let english = defaults.string(forKey: currentModeKey) == InputMode.english.rawValue
        vietkey_set_mode(english ? 1 : 0)
        let toneStyle = ToneStyle(rawValue: defaults.string(forKey: "rustkey.toneStyle") ?? "") ?? .old
        vietkey_set_tone_style(toneStyle == .old ? 0 : 1)
        let method = InputMethod(rawValue: defaults.string(forKey: "rustkey.inputMethod") ?? "") ?? .telex
        vietkey_set_input_method(method == .vni ? 1 : 0)
        vietkey_set_capitalize_sentences(defaults.bool(forKey: "rustkey.capitalizeSentences") ? 1 : 0)
        vietkey_set_escape_restores(defaults.object(forKey: "rustkey.escapeRestores") as? Bool ?? true ? 1 : 0)
        vietkey_set_quick_telex(defaults.bool(forKey: "rustkey.quickTelex") ? 1 : 0)
        vietkey_set_quick_consonants(defaults.bool(forKey: "rustkey.quickConsonants") ? 1 : 0)
        let learned = LearnedWords(directory: directory)
        vietkey_clear_learned_words()
        learned.applyToEngine()
        _ = AbbreviationStore(directory: directory)
        return learned
    }
}
