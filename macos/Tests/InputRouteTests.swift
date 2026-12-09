import Foundation

@main
struct InputRouteTests {
    static func main() {
        var failures = 0
        failures += routeFailures()
        failures += anotherSourceFailures()
        failures += budgetFailures()
        failures += compatibleFailures()
        if failures > 0 {
            exit(1)
        }
        print("input route tests: all cases pass")
    }

    static func check(_ name: String, _ actual: InputRoute, _ expected: InputRoute) -> Int {
        guard actual == expected else {
            print("FAIL \(name): \(actual) != \(expected)")
            return 1
        }
        return 0
    }

    static func route(
        rustkeySelected: Bool = true,
        vietnamese: Bool = true,
        secure: Bool = false,
        _ bundleID: String?
    ) -> InputRoute {
        InputRoute.decide(
            rustkeySelected: rustkeySelected,
            vietnamese: vietnamese,
            secure: secure,
            bundleID: bundleID
        )
    }

    // AC-004: only the three browsers, with Vietnamese on and Secure Input off.
    static func routeFailures() -> Int {
        var failures = 0
        for browser in ["com.google.Chrome", "com.google.chrome", "com.coccoc.CocCoc", "com.microsoft.edgemac"] {
            failures += check("\(browser) goes to the input method", route(browser), .inputMethod)
            failures += check("\(browser) in English stays on the tap", route(vietnamese: false, browser), .tap)
            failures += check("\(browser) under Secure Input stays on the tap", route(secure: true, browser), .tap)
        }
        for other in ["com.github.Electron", "com.zalo.desktop", "com.microsoft.VSCode", "com.apple.TextEdit",
                      "com.apple.Terminal", "com.apple.Spotlight", "com.google.Chrome.helper", ""] {
            failures += check("\(other) stays on the tap", route(other), .tap)
        }
        failures += check("no app stays on the tap", route(nil), .tap)
        for browser in ["com.google.Chrome", "com.apple.Safari"] {
            failures += check("isBrowser \(browser)", InputRoute.isBrowser(browser) ? .inputMethod : .tap,
                              browser == "com.apple.Safari" ? .tap : .inputMethod)
        }
        return failures
    }

    // With any other source selected (ABC), the tap types everywhere as in 0.4.7, browsers included.
    static func anotherSourceFailures() -> Int {
        var failures = 0
        for app in ["com.google.Chrome", "com.apple.TextEdit", "com.apple.Terminal"] {
            failures += check("ABC selected in \(app) stays on the tap", route(rustkeySelected: false, app), .tap)
        }
        return failures
    }

    // AC-010: the decision is on every key's path (Constitution §IV, 1 ms per key).
    static func budgetFailures() -> Int {
        let apps = ["com.google.Chrome", "com.apple.TextEdit", "com.microsoft.edgemac", "com.apple.Terminal"]
        let rounds = 100_000
        var routed = 0
        let start = DispatchTime.now().uptimeNanoseconds
        for index in 0..<rounds {
            if route(apps[index % apps.count]) == .inputMethod {
                routed += 1
            }
        }
        let perKey = Double(DispatchTime.now().uptimeNanoseconds - start) / Double(rounds)
        guard routed == rounds / 2, perKey < 1_000_000 else {
            print("FAIL budget: \(perKey) ns per decision, \(routed) routed")
            return 1
        }
        return 0
    }

    // AC-020: the input method types only beside a Rustkey at least its own version.
    static func compatibleFailures() -> Int {
        var failures = 0
        let cases: [(String, String?, [String], Bool)] = [
            ("no Rustkey running", "12", [], true),
            ("the same version", "12", ["12"], true),
            ("a newer Rustkey", "12", ["13"], true),
            ("0.4.7 after a downgrade", "12", ["11"], false),
            ("by number, not text", "9", ["10"], true),
            ("one older among several", "12", ["12", "11"], false),
            ("an unreadable version", "12", [""], false),
            ("no version of its own", nil, ["11"], true),
        ]
        for (name, own, running, expected) in cases {
            if InputRoute.rustkeyCompatible(ownVersion: own, runningVersions: running) != expected {
                print("FAIL compatible \(name): expected \(expected)")
                failures += 1
            }
        }
        return failures
    }
}
