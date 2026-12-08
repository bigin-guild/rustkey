import Foundation

@main
struct InputRouteTests {
    static func main() {
        var failures = 0
        failures += routeFailures()
        failures += anotherSourceFailures()
        failures += notAdoptedFailures()
        failures += budgetFailures()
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
        adopted: Bool = true,
        rustkeySelected: Bool = true,
        vietnamese: Bool = true,
        secure: Bool = false,
        _ bundleID: String?
    ) -> InputRoute {
        InputRoute.decide(
            adopted: adopted,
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

    // AC-014: once the source is Rustkey's switch, another source turns Rustkey off.
    static func anotherSourceFailures() -> Int {
        var failures = 0
        for app in ["com.google.Chrome", "com.apple.TextEdit", "com.apple.Terminal"] {
            failures += check("ABC selected in \(app) changes nothing", route(rustkeySelected: false, app), .off)
        }
        return failures
    }

    // AC-015: before the user has taken the source up, the tap types everywhere as today.
    static func notAdoptedFailures() -> Int {
        var failures = 0
        for app in ["com.google.Chrome", "com.apple.TextEdit"] {
            failures += check("not adopted in \(app) types as today",
                              route(adopted: false, rustkeySelected: false, app), .tap)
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
}
