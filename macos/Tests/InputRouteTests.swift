import Foundation
import WebKit

@main
struct InputRouteTests {
    static func main() {
        var failures = 0
        failures += routeFailures()
        failures += anotherSourceFailures()
        failures += budgetFailures()
        failures += compatibleFailures()
        failures += machOFailures()
        failures += webKitRouteFailures()
        failures += unbundledWebKitFailures()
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

    /// A 64-bit Mach-O header with one load command for `dylib`, as a linker writes it.
    static func machO(loading dylib: String, command: UInt32 = 0xC) -> Data {
        var path = Array(dylib.utf8) + [0]
        while (24 + path.count) % 8 != 0 {
            path.append(0)
        }
        let size = UInt32(24 + path.count)
        var data = Data()
        for word: UInt32 in [0xFEED_FACF, 0x0100_000C, 0, 2, 1, size, 0, 0, command, size, 24, 0, 0, 0] {
            withUnsafeBytes(of: word.littleEndian) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: path)
        return data
    }

    /// A universal file holding `slice` at a page offset, as `lipo` writes it.
    static func universal(_ slice: Data) -> Data {
        var data = Data()
        for word: UInt32 in [0xCAFE_BABE, 1, 0x0100_000C, 0, 0x4000, UInt32(slice.count), 14] {
            withUnsafeBytes(of: word.bigEndian) { data.append(contentsOf: $0) }
        }
        data.append(Data(count: 0x4000 - data.count))
        data.append(slice)
        return data
    }

    static func file(_ name: String, _ data: Data) -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("rustkey-route-\(getpid())-\(name)")
        try? data.write(to: url)
        return url
    }

    static let webKit = "/System/Library/Frameworks/WebKit.framework/Versions/A/WebKit"

    // 2026-12-13-m-webkit-app-typing AC-002: WebKit is read from the load commands, thin or universal.
    static func machOFailures() -> Int {
        _ = WKWebView.self
        var failures = 0
        let own = URL(fileURLWithPath: CommandLine.arguments[0])
        let cases: [(String, URL, Bool)] = [
            ("this test, linked with WebKit", own, true),
            ("a thin file loading WebKit", file("thin", machO(loading: webKit)), true),
            ("a weak WebKit load", file("weak", machO(loading: webKit, command: 0x8000_0018)), true),
            ("a universal file loading WebKit", file("fat", universal(machO(loading: webKit))), true),
            ("a file loading only Foundation", file("foundation", machO(loading: "/System/Library/Frameworks/Foundation.framework/Versions/C/Foundation")), false),
            ("an Electron-style framework", file("electron", machO(loading: "@rpath/Electron Framework.framework/Electron Framework")), false),
            ("a universal system tool", URL(fileURLWithPath: "/usr/bin/true"), false),
            ("text, not Mach-O", file("text", Data("#!/bin/sh\nWebKit.framework\n".utf8)), false),
            ("a truncated header", file("short", machO(loading: webKit).prefix(40)), false),
            ("a missing file", URL(fileURLWithPath: "/nonexistent/rustkey-app"), false),
        ]
        // A bundle ID of its own for each file: the answer is kept per app.
        for (index, (name, url, expected)) in cases.enumerated()
            where InputRoute.isWebKitApp("dev.rustkey.tests.load-\(index)", executable: { _ in url }) != expected {
            print("FAIL WebKit load in \(name): expected \(expected)")
            failures += 1
        }
        return failures
    }

    // 2026-12-13-m-webkit-app-typing AC-001, AC-003: a non-Apple WebKit app goes to the input method;
    // Apple's apps and Electron apps don't; each app's executable is read once.
    static func webKitRouteFailures() -> Int {
        var failures = 0
        let webKitApp = file("tauri", machO(loading: webKit))
        let electron = file("electron-app", machO(loading: "@rpath/Electron Framework.framework/Electron Framework"))
        var lookups: [String] = []
        let executable: (String) -> URL? = { id in
            lookups.append(id)
            return id.hasPrefix("com.github.") ? electron : webKitApp
        }
        func routed(rustkeySelected: Bool = true, vietnamese: Bool = true, secure: Bool = false, _ id: String) -> InputRoute {
            InputRoute.decide(rustkeySelected: rustkeySelected, vietnamese: vietnamese, secure: secure, bundleID: id, executable: executable)
        }
        failures += check("a Tauri app goes to the input method", routed("dev.tammai.agentfactory"), .inputMethod)
        failures += check("a Tauri app with ABC stays on the tap", routed(rustkeySelected: false, "dev.tammai.agentfactory"), .tap)
        failures += check("a Tauri app in English stays on the tap", routed(vietnamese: false, "dev.tammai.agentfactory"), .tap)
        failures += check("a Tauri app under Secure Input stays on the tap", routed(secure: true, "dev.tammai.agentfactory"), .tap)
        for apple in ["com.apple.Safari", "com.apple.TextEdit", "com.apple.mail"] {
            failures += check("\(apple) stays on the tap", routed(apple), .tap)
            if InputRoute.isWebKitApp(apple, executable: executable) {
                print("FAIL \(apple) counted as a WebKit app")
                failures += 1
            }
        }
        failures += check("an Electron app stays on the tap", routed("com.github.Electron"), .tap)
        if !InputRoute.isWebKitApp("dev.tammai.agentfactory", executable: executable) {
            print("FAIL the Tauri app is not a WebKit app")
            failures += 1
        }
        _ = routed("dev.tammai.agentfactory")
        let reads = lookups.filter { $0 == "dev.tammai.agentfactory" }.count
        if reads != 1 || lookups.contains(where: { $0.hasPrefix("com.apple.") }) {
            print("FAIL lookups: \(lookups)")
            failures += 1
        }
        failures += check("Chrome still goes to the input method", routed("com.google.Chrome"), .inputMethod)
        // Not found yet (launching, or the other process asked first): ask again at the next key,
        // so the tap and the input method never settle on different answers.
        var found = false
        let later: (String) -> URL? = { _ in found ? webKitApp : nil }
        _ = InputRoute.isWebKitApp("dev.example.launching", executable: later)
        found = true
        if !InputRoute.isWebKitApp("dev.example.launching", executable: later) {
            print("FAIL an app not found at first stays a non-WebKit app")
            failures += 1
        }
        let locked = file("locked", machO(loading: webKit))
        chmod(locked.path, 0)
        _ = InputRoute.isWebKitApp("dev.example.unreadable", executable: { _ in locked })
        chmod(locked.path, 0o644)
        if !InputRoute.isWebKitApp("dev.example.unreadable", executable: { _ in locked }) {
            print("FAIL an executable unreadable at first stays a non-WebKit app")
            failures += 1
        }
        return failures
    }

    // 2026-12-18-m-unbundled-webkit-typing AC-001, AC-002, AC-004: an app with no bundle ID (a Tauri
    // dev binary run from target/debug) is recognised from its process's executable, read once per
    // path; a bundled app keeps the bundle-ID lookup; the route stays on the tap.
    static func unbundledWebKitFailures() -> Int {
        var failures = 0
        let webKitBinary = file("unbundled-tauri", machO(loading: webKit))
        let electronBinary = file("unbundled-electron", machO(loading: "@rpath/Electron Framework.framework/Electron Framework"))
        var asked: [pid_t] = []
        let processes: [pid_t: URL] = [4101: webKitBinary, 4102: electronBinary]
        let processExecutable: (pid_t) -> URL? = { pid in
            asked.append(pid)
            return processes[pid]
        }
        let noBundle: (String) -> URL? = { _ in nil }
        func target(_ bundleID: String?, _ pid: pid_t, bundled: @escaping (String) -> URL? = noBundle) -> Bool {
            InputRoute.isWebKitTarget(bundleID: bundleID, pid: pid, executable: bundled, processExecutable: processExecutable)
        }
        // AC-001
        if !target(nil, 4101) {
            print("FAIL a WebKit binary with no bundle ID is not a WebKit app")
            failures += 1
        }
        if !target("", 4101) {
            print("FAIL an empty bundle ID is not read from the process")
            failures += 1
        }
        if target(nil, 4102) {
            print("FAIL an Electron binary with no bundle ID counted as a WebKit app")
            failures += 1
        }
        if target(nil, 4199) {
            print("FAIL a process with no executable counted as a WebKit app")
            failures += 1
        }
        asked.removeAll()
        if target(nil, 0) || target(nil, -1) || !asked.isEmpty {
            print("FAIL a missing pid was looked up or counted: \(asked)")
            failures += 1
        }
        // Read once per path: the file changing afterwards doesn't change the answer.
        try? machO(loading: "/usr/lib/libSystem.B.dylib").write(to: webKitBinary)
        if !target(nil, 4101) {
            print("FAIL the executable was read again on a later key")
            failures += 1
        }
        // Not found yet (still launching): asked again at the next key.
        var launched = false
        let launching = file("unbundled-launching", machO(loading: webKit))
        let late: (pid_t) -> URL? = { _ in launched ? launching : nil }
        _ = InputRoute.isWebKitTarget(bundleID: nil, pid: 4103, executable: noBundle, processExecutable: late)
        launched = true
        if !InputRoute.isWebKitTarget(bundleID: nil, pid: 4103, executable: noBundle, processExecutable: late) {
            print("FAIL a process not found at first stays a non-WebKit app")
            failures += 1
        }
        // AC-002: a bundled app is looked up by its bundle ID, never by its process.
        asked.removeAll()
        let tauri = file("bundled-tauri", machO(loading: webKit))
        if !target("dev.example.bundledtauri", 4102, bundled: { _ in tauri }) || !asked.isEmpty {
            print("FAIL a bundled WebKit app was not found by its bundle ID: asked \(asked)")
            failures += 1
        }
        if target("com.apple.Safari", 4101) || !asked.isEmpty {
            print("FAIL an Apple app was read from its process")
            failures += 1
        }
        // AC-004: with the Rustkey input source selected, an app with no bundle ID stays on the tap.
        failures += check(
            "an unbundled WebKit app stays on the tap",
            InputRoute.decide(rustkeySelected: true, vietnamese: true, secure: false, bundleID: nil, executable: noBundle),
            .tap
        )
        return failures
    }
}
