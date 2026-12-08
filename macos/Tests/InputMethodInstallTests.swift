import Foundation

@main
struct InputMethodInstallTests {
    static func main() {
        var failures = 0
        failures += installFailures()
        failures += sameVersionFailures()
        if failures > 0 {
            exit(1)
        }
        print("input method install tests: all cases pass")
    }

    static func bundle(in folder: URL, id: String, version: String) -> URL {
        let url = folder.appendingPathComponent(InputMethodInstall.bundleName)
        try? FileManager.default.createDirectory(at: url.appendingPathComponent("Contents"), withIntermediateDirectories: true)
        let info: NSDictionary = ["CFBundleIdentifier": id, "CFBundleVersion": version]
        info.write(to: url.appendingPathComponent("Contents/Info.plist"), atomically: true)
        return url
    }

    static func installedVersion(in folder: URL) -> String? {
        let info = NSDictionary(contentsOf: folder.appendingPathComponent(InputMethodInstall.bundleName + "/Contents/Info.plist"))
        return info?["CFBundleVersion"] as? String
    }

    static func freshFolder() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("rustkey-im-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    // AC-009: copied when missing or older, kept when the same or newer, another bundle left alone.
    static func installFailures() -> Int {
        var failures = 0
        let id = InputMethodInstall.bundleID
        let cases: [(String, (id: String, version: String)?, String, InputMethodInstall.Action, String?)] = [
            ("missing", nil, "12", .copied, "12"),
            ("older", (id, "9"), "12", .copied, "12"),
            ("older by number, not text", (id, "9"), "10", .copied, "10"),
            ("same", (id, "12"), "12", .kept, "12"),
            ("newer", (id, "13"), "12", .kept, "13"),
            ("another bundle", ("com.example.inputmethod.Other", "1"), "12", .leftAlone, "1"),
        ]
        for (name, installed, bundledVersion, expected, version) in cases {
            let source = freshFolder()
            let target = freshFolder().appendingPathComponent("Input Methods", isDirectory: true)
            let bundled = bundle(in: source, id: id, version: bundledVersion)
            if let installed {
                try? FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
                _ = bundle(in: target, id: installed.id, version: installed.version)
            }
            let action = InputMethodInstall.install(bundled: bundled, into: target)
            if action != expected || installedVersion(in: target) != version {
                print("FAIL \(name): \(action), version \(installedVersion(in: target) ?? "nil")")
                failures += 1
            }
        }
        return failures
    }

    // AC-019: a copy of the same version is replaced only when its contents differ.
    static func sameVersionFailures() -> Int {
        var failures = 0
        let id = InputMethodInstall.bundleID
        for (name, installedExtra, bundledExtra, expected) in [
            ("same version, same contents", "a", "a", InputMethodInstall.Action.kept),
            ("same version, different contents", "old", "new", .copied),
        ] {
            let source = freshFolder()
            let target = freshFolder().appendingPathComponent("Input Methods", isDirectory: true)
            let bundled = bundle(in: source, id: id, version: "12")
            try? bundledExtra.write(to: bundled.appendingPathComponent("Contents/program"), atomically: true, encoding: .utf8)
            try? FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
            let installed = bundle(in: target, id: id, version: "12")
            try? installedExtra.write(to: installed.appendingPathComponent("Contents/program"), atomically: true, encoding: .utf8)
            let action = InputMethodInstall.install(bundled: bundled, into: target)
            let program = try? String(contentsOf: installed.appendingPathComponent("Contents/program"), encoding: .utf8)
            if action != expected || program != bundledExtra {
                print("FAIL \(name): \(action), program \(program ?? "nil")")
                failures += 1
            }
        }
        // A newer copy stays even when its contents differ.
        let source = freshFolder()
        let target = freshFolder().appendingPathComponent("Input Methods", isDirectory: true)
        let bundled = bundle(in: source, id: id, version: "12")
        try? FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        let installed = bundle(in: target, id: id, version: "13")
        try? "newer".write(to: installed.appendingPathComponent("Contents/program"), atomically: true, encoding: .utf8)
        let action = InputMethodInstall.install(bundled: bundled, into: target)
        if action != .kept || installedVersion(in: target) != "13" {
            print("FAIL newer with other contents: \(action)")
            failures += 1
        }
        return failures
    }
}
