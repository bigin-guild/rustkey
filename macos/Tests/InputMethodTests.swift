import Foundation

@main
struct InputMethodTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func main() {
        vniIsChosenAndRemembered()
        if failures > 0 {
            exit(1)
        }
        print("input method tests: all cases pass")
    }

    // `a` then the 1 key: á in VNI, two letters in Telex.
    static func typesVNI() -> Bool {
        vietkey_reset()
        _ = vietkey_process_key(0, 0, 0)
        let result = vietkey_process_key(18, 0, 0)
        vietkey_reset()
        return result.action == VIETKEY_REPLACE
    }

    static func vniIsChosenAndRemembered() {
        let name = "dev.rustkey.input-method-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }

        vietkey_init(0)
        let state = AppState(defaults: defaults, ownBundleID: "dev.rustkey.app")
        expect(state.inputMethod == .telex, "the default is \(state.inputMethod)")
        expect(!typesVNI(), "Telex marked a1")

        state.setInputMethod(.vni)
        expect(state.inputMethod == .vni, "VNI was not chosen")
        expect(typesVNI(), "VNI did not reach the engine")

        // A new launch: the engine starts in Telex until the setting is applied.
        vietkey_init(0)
        let relaunched = AppState(defaults: defaults, ownBundleID: "dev.rustkey.app")
        expect(relaunched.inputMethod == .vni, "VNI was not remembered")
        expect(typesVNI(), "the remembered VNI did not reach the engine")
    }
}
