import Foundation

@main
struct NoSentenceCapitalTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    /// The text the B key gives after `keycodes`, or nil when it passes through as typed.
    static func letterAfter(_ keycodes: [UInt16]) -> String? {
        for keycode in keycodes {
            _ = vietkey_process_key(keycode, 0, 0)
        }
        let result = vietkey_process_key(11, 0, 0)
        defer { vietkey_reset() }
        guard result.action != VIETKEY_PASS_THROUGH, let text = result.text else {
            return nil
        }
        return String(cString: text)
    }

    static func main() {
        let name = "dev.rustkey.no-sentence-capital-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }
        // AC-001: an older version left the setting on; macOS capitalizes now, Rustkey never does.
        defaults.set(true, forKey: "rustkey.capitalizeSentences")

        vietkey_init(0)
        _ = AppState(defaults: defaults)
        let afterMark = letterAfter([0, 47, 49])
        expect(afterMark == nil, "b after \"a. \" gives \(String(describing: afterMark))")
        let afterReturn = letterAfter([0, 36])
        expect(afterReturn == nil, "b after Return gives \(String(describing: afterReturn))")

        if failures > 0 {
            exit(1)
        }
        print("no sentence capital tests: all cases pass")
    }
}
