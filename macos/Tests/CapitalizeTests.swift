import Foundation

@main
struct CapitalizeTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    /// The text the B key gives right after ". ", or nil when it passes through as typed.
    static func letterAfterSentence() -> String? {
        _ = vietkey_process_key(47, 0, 0)
        _ = vietkey_process_key(49, 0, 0)
        let result = vietkey_process_key(11, 0, 0)
        defer { vietkey_reset() }
        guard result.action != VIETKEY_PASS_THROUGH, let text = result.text else {
            return nil
        }
        return String(cString: text)
    }

    static func main() {
        let name = "dev.rustkey.capitalize-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }

        vietkey_init(0)
        let state = AppState(defaults: defaults)
        expect(!state.capitalizeSentences, "on by default")
        expect(letterAfterSentence() == nil, "the engine capitalizes with the setting off")

        state.setCapitalizeSentences(true)
        expect(state.capitalizeSentences, "the setter didn't take")
        expect(letterAfterSentence() == "B", "the setter didn't reach the engine: \(String(describing: letterAfterSentence()))")

        // A relaunch: a fresh engine, then the stored setting.
        vietkey_init(0)
        expect(letterAfterSentence() == nil, "a fresh engine capitalizes before the setting is applied")
        let relaunched = AppState(defaults: defaults)
        expect(relaunched.capitalizeSentences, "the setting didn't persist")
        expect(letterAfterSentence() == "B", "the stored setting isn't applied at launch")

        relaunched.setCapitalizeSentences(false)
        expect(letterAfterSentence() == nil, "turning it off didn't reach the engine")
        expect(!AppState(defaults: defaults).capitalizeSentences, "off didn't persist")

        if failures > 0 {
            exit(1)
        }
        print("capitalize tests: all cases pass")
    }
}
