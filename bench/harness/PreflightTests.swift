import Foundation

@main
struct PreflightTests {
    static func main() {
        var failures = 0
        failures += refusalFailures()
        if failures > 0 {
            exit(1)
        }
        print("preflight tests: all cases pass")
    }

    static func check(_ ok: Bool, _ what: String) -> Int {
        if ok { return 0 }
        print("FAIL \(what)")
        return 1
    }

    static let abc = "com.apple.keylayout.ABC"
    static let telex = "com.apple.inputmethod.VietnameseIM.VietnameseTelex"

    // AC-010: refuse without trust, with a second IME, or with the wrong source.
    static func refusalFailures() -> Int {
        var failures = 0

        let untrusted = preflight(target: .rustkey, trusted: false, runningIMEs: ["rustkey"], inputSourceID: abc)
        failures += check(untrusted.contains(.notTrusted), "untrusted is refused: \(untrusted)")
        let message = untrusted.map(describe).joined(separator: "\n")
        failures += check(message.contains("Privacy & Security") && message.contains("Accessibility"),
                          "the message names the System Settings pane: \(message)")

        let two = preflight(target: .rustkey, trusted: true, runningIMEs: ["rustkey", "evkey"], inputSourceID: abc)
        failures += check(two.contains(.conflictingIMEs(["evkey"])), "a second IME is refused: \(two)")

        let tapUnderBuiltin = preflight(target: .builtin, trusted: true, runningIMEs: ["openkey"], inputSourceID: telex)
        failures += check(tapUnderBuiltin.contains(.conflictingIMEs(["openkey"])), "an event-tap IME under built-in Telex is refused: \(tapUnderBuiltin)")

        let telexForTap = preflight(target: .evkey, trusted: true, runningIMEs: ["evkey"], inputSourceID: telex)
        failures += check(telexForTap.contains { if case .wrongInputSource = $0 { return true }; return false },
                          "an event-tap app needs a plain layout, not Telex: \(telexForTap)")

        let abcForBuiltin = preflight(target: .builtin, trusted: true, runningIMEs: [], inputSourceID: abc)
        failures += check(abcForBuiltin.contains { if case .wrongInputSource = $0 { return true }; return false },
                          "built-in Telex needs the Telex source selected: \(abcForBuiltin)")

        let notRunning = preflight(target: .openkey, trusted: true, runningIMEs: [], inputSourceID: abc)
        failures += check(notRunning.contains(.targetNotRunning("openkey")), "the app under test must be running: \(notRunning)")

        let ready = preflight(target: .rustkey, trusted: true, runningIMEs: ["rustkey"], inputSourceID: abc)
        failures += check(ready.isEmpty, "a clean setup passes: \(ready)")

        let builtinReady = preflight(target: .builtin, trusted: true, runningIMEs: [], inputSourceID: telex)
        failures += check(builtinReady.isEmpty, "built-in Telex alone passes: \(builtinReady)")

        for problem in [PreflightProblem.notTrusted, .conflictingIMEs(["evkey"]), .targetNotRunning("openkey"),
                        .wrongInputSource(expected: "Telex", actual: abc)] {
            failures += check(!describe(problem).isEmpty, "every problem has a message: \(problem)")
        }
        return failures
    }
}
