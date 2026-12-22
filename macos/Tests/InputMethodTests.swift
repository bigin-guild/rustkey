import Foundation

@main
struct InputMethodTests {
    static func main() {
        vniIsChosenAndRemembered()
        quickTelexIsChosenAndRemembered()
        quickConsonantsAreChosenAndRemembered()
        conclude("input method tests: all cases pass")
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
        let defaults = freshDefaults()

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

    // The second c of `cc` makes `ch` only with Quick Telex.
    static func typesQuickTelex() -> Bool {
        vietkey_reset()
        _ = vietkey_process_key(8, 0, 0)
        let result = vietkey_process_key(8, 0, 0)
        vietkey_reset()
        guard result.action == VIETKEY_REPLACE, let text = result.text else {
            return false
        }
        return String(cString: text) == "ch"
    }

    static func quickTelexIsChosenAndRemembered() {
        let defaults = freshDefaults()

        vietkey_init(0)
        let state = AppState(defaults: defaults, ownBundleID: "dev.rustkey.app")
        expect(!state.quickTelex, "Quick Telex is on by default")
        expect(!typesQuickTelex(), "cc became ch with Quick Telex off")

        state.setQuickTelex(true)
        expect(state.quickTelex, "Quick Telex was not turned on")
        expect(typesQuickTelex(), "Quick Telex did not reach the engine")

        // A new launch: the engine starts without it until the setting is applied.
        vietkey_init(0)
        expect(!typesQuickTelex(), "a fresh engine has Quick Telex on")
        let relaunched = AppState(defaults: defaults, ownBundleID: "dev.rustkey.app")
        expect(relaunched.quickTelex, "Quick Telex was not remembered")
        expect(typesQuickTelex(), "the remembered Quick Telex did not reach the engine")

        expect(relaunched.telexOptionsAvailable, "Quick Telex is unavailable with Telex")
        relaunched.setInputMethod(.vni)
        expect(!relaunched.telexOptionsAvailable, "Quick Telex is available with VNI")
        relaunched.setInputMethod(.telex)

        relaunched.setQuickTelex(false)
        expect(!typesQuickTelex(), "turning Quick Telex off did not reach the engine")
        expect(!AppState(defaults: defaults, ownBundleID: "dev.rustkey.app").quickTelex, "off was not remembered")
    }

    // `f` starting a word makes `ph` only with Quick consonants.
    static func typesQuickConsonants() -> Bool {
        vietkey_reset()
        let result = vietkey_process_key(3, 0, 0)
        vietkey_reset()
        guard result.action == VIETKEY_REPLACE, let text = result.text else {
            return false
        }
        return String(cString: text) == "ph"
    }

    static func quickConsonantsAreChosenAndRemembered() {
        let defaults = freshDefaults()

        vietkey_init(0)
        let state = AppState(defaults: defaults, ownBundleID: "dev.rustkey.app")
        expect(!state.quickConsonants, "Quick consonants are on by default")
        expect(!typesQuickConsonants(), "f became ph with Quick consonants off")

        state.setQuickConsonants(true)
        expect(state.quickConsonants, "Quick consonants were not turned on")
        expect(typesQuickConsonants(), "Quick consonants did not reach the engine")

        vietkey_init(0)
        expect(!typesQuickConsonants(), "a fresh engine has Quick consonants on")
        let relaunched = AppState(defaults: defaults, ownBundleID: "dev.rustkey.app")
        expect(relaunched.quickConsonants, "Quick consonants were not remembered")
        expect(typesQuickConsonants(), "the remembered Quick consonants did not reach the engine")

        relaunched.setInputMethod(.vni)
        expect(!relaunched.telexOptionsAvailable, "the Quick settings are available with VNI")
        relaunched.setInputMethod(.telex)

        relaunched.setQuickConsonants(false)
        expect(!typesQuickConsonants(), "turning Quick consonants off did not reach the engine")
        expect(!AppState(defaults: defaults, ownBundleID: "dev.rustkey.app").quickConsonants, "off was not remembered")
    }
}
