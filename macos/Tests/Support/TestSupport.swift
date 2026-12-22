import Foundation

var failures = 0

func expect(_ condition: Bool, _ message: String) {
    if !condition {
        print("FAIL \(message)")
        failures += 1
    }
}

/// For tests whose cases return their own failure count: 1 when `ok` is false.
func check(_ ok: Bool, _ message: String) -> Int {
    if ok {
        return 0
    }
    print("FAIL \(message)")
    return 1
}

/// Ends a test that counts with `failures`: exits 1 after a failure, else prints `passed`.
func conclude(_ passed: String) {
    if failures > 0 {
        exit(1)
    }
    print(passed)
}

private var throwawaySuites: [String] = []
private var throwawayDirectories: [URL] = []

// At exit, so a test that stops early still leaves nothing behind.
private let cleanUpAtExit: Void = {
    atexit {
        for suite in throwawaySuites {
            UserDefaults.standard.removePersistentDomain(forName: suite)
        }
        for directory in throwawayDirectories {
            try? FileManager.default.removeItem(at: directory)
        }
    }
}()

/// A suite name no other run uses; its settings are removed when the test exits.
func freshSuite() -> String {
    _ = cleanUpAtExit
    let name = "dev.rustkey.tests.\(UUID().uuidString)"
    throwawaySuites.append(name)
    return name
}

func freshDefaults() -> UserDefaults {
    let name = freshSuite()
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

/// A new, empty directory, removed when the test exits.
func freshDirectory() -> URL {
    _ = cleanUpAtExit
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("rustkey-tests-\(UUID().uuidString)", isDirectory: true)
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    throwawayDirectories.append(url)
    return url
}
