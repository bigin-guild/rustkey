import Foundation

/// The app under test. Event-tap apps read keys from a plain layout; built-in
/// Telex is an input source of its own.
enum Target: String, CaseIterable {
    case rustkey, builtin, evkey, openkey

    var isEventTap: Bool { self != .builtin }
}

enum PreflightProblem: Equatable {
    case notTrusted
    case conflictingIMEs([String])
    case targetNotRunning(String)
    case wrongInputSource(expected: String, actual: String)
}

/// What stops a run before any key is posted. `runningIMEs` holds the
/// event-tap IMEs found running (`rustkey`, `evkey`, `openkey`).
func preflight(target: Target, trusted: Bool, runningIMEs: [String], inputSourceID: String) -> [PreflightProblem] {
    var problems: [PreflightProblem] = []
    if !trusted {
        problems.append(.notTrusted)
    }
    let others = runningIMEs.filter { $0 != target.rawValue }
    if !others.isEmpty {
        problems.append(.conflictingIMEs(others))
    }
    if target.isEventTap && !runningIMEs.contains(target.rawValue) {
        problems.append(.targetNotRunning(target.rawValue))
    }
    if target.isEventTap {
        // RKBench posts US ANSI keycodes: another layout would type other letters.
        if !["com.apple.keylayout.ABC", "com.apple.keylayout.US"].contains(inputSourceID) {
            problems.append(.wrongInputSource(expected: "the ABC or U.S. layout", actual: inputSourceID))
        }
    } else if !(inputSourceID.contains("Vietnamese") && inputSourceID.contains("Telex")) {
        problems.append(.wrongInputSource(expected: "Vietnamese – Telex", actual: inputSourceID))
    }
    return problems
}

func describe(_ problem: PreflightProblem) -> String {
    switch problem {
    case .notTrusted:
        return "RKBench needs Accessibility access to post keys: turn it on in System Settings → Privacy & Security → Accessibility, then run again."
    case .conflictingIMEs(let names):
        return "Quit \(names.joined(separator: ", ")) first: two input apps on one key stream would measure each other."
    case .targetNotRunning(let name):
        return "Start \(name) and set it to Telex before running."
    case .wrongInputSource(let expected, let actual):
        return "Select \(expected) in the menu bar's input menu (now: \(actual))."
    }
}
