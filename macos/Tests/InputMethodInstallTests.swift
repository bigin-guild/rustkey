import Foundation

@main
struct InputMethodInstallTests {
    static func main() {
        var failures = 0
        failures += installFailures()
        failures += sameVersionFailures()
        failures += releaseVersionFailures()
        failures += failedCopyFailures()
        failures += addedFailures()
        if failures > 0 {
            exit(1)
        }
        print("input method install tests: all cases pass")
    }

    // AC-005: only a source macOS lists but keeps disabled is one the user still has to add;
    // with none listed (a failed install, someone else's bundle) there is nothing to offer.
    static func addedFailures() -> Int {
        var failures = 0
        func check(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }
        check(!InputMethodInstall.isAdded(enabled: [false]), "a registered, disabled source read as added")
        check(InputMethodInstall.isAdded(enabled: [true]), "an enabled source read as not added")
        check(InputMethodInstall.isAdded(enabled: [false, true]), "one enabled source of two read as not added")
        check(InputMethodInstall.isAdded(enabled: []), "no source listed was offered for adding")
        return failures
    }

    /// `version` is the release version (`CFBundleShortVersionString`); the build number stays the same,
    /// as it may across releases.
    static func bundle(in folder: URL, id: String, version: String, build: String = "11") -> URL {
        let url = folder.appendingPathComponent(InputMethodInstall.bundleName)
        try? FileManager.default.createDirectory(at: url.appendingPathComponent("Contents"), withIntermediateDirectories: true)
        let info: NSDictionary = ["CFBundleIdentifier": id, "CFBundleShortVersionString": version, "CFBundleVersion": build]
        info.write(to: url.appendingPathComponent("Contents/Info.plist"), atomically: true)
        return url
    }

    static func installedVersion(in folder: URL) -> String? {
        let info = NSDictionary(contentsOf: folder.appendingPathComponent(InputMethodInstall.bundleName + "/Contents/Info.plist"))
        return info?["CFBundleShortVersionString"] as? String
    }

    // Release raises CFBundleShortVersionString and checks it; the build number may stay the same.
    static func releaseVersionFailures() -> Int {
        let source = freshFolder()
        let target = freshFolder().appendingPathComponent("Input Methods", isDirectory: true)
        let bundled = bundle(in: source, id: InputMethodInstall.bundleID, version: "0.4.8", build: "11")
        try? FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        _ = bundle(in: target, id: InputMethodInstall.bundleID, version: "0.4.7", build: "11")
        let action = InputMethodInstall.install(bundled: bundled, into: target)
        if action != .copied || installedVersion(in: target) != "0.4.8" {
            print("FAIL 0.4.7 with the same build number was not replaced by 0.4.8: \(action)")
            return 1
        }
        return 0
    }

    // A copy that fails part-way leaves nothing behind in the folder macOS scans.
    static func failedCopyFailures() -> Int {
        let source = freshFolder()
        let target = freshFolder().appendingPathComponent("Input Methods", isDirectory: true)
        let bundled = bundle(in: source, id: InputMethodInstall.bundleID, version: "0.4.8")
        let unreadable = bundled.appendingPathComponent("Contents/program")
        try? "x".write(to: unreadable, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: unreadable.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: unreadable.path) }
        let action = InputMethodInstall.install(bundled: bundled, into: target)
        let left = (try? FileManager.default.contentsOfDirectory(atPath: target.path)) ?? []
        if action != .failed || !left.isEmpty {
            print("FAIL a failed copy: \(action), left \(left)")
            return 1
        }
        return 0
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
