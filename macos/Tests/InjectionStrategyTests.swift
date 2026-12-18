import Foundation

@main
struct InjectionStrategyTests {
    static func main() {
        var failures = 0
        failures += mappingFailures()
        failures += capFailures()
        failures += budgetFailures()
        failures += editFailures()
        failures += webKitStrategyFailures()
        failures += unbundledStrategyFailures()
        if failures > 0 {
            exit(1)
        }
        print("strategy tests: all cases pass")
    }

    static func mappingFailures() -> Int {
        let cases: [(String?, InjectionStrategy)] = [
            ("com.google.Chrome", .selectChangedTail),
            ("com.google.chrome", .selectChangedTail),
            ("com.coccoc.CocCoc", .selectChangedTail),
            ("com.microsoft.edgemac", .selectChangedTail),
            ("com.apple.campo", .selectThenRetype),
            ("com.apple.Spotlight", .selectThenRetype),
            ("com.apple.Terminal", .perCharacter),
            ("com.todesktop.230313mzl4w4u92", .perCharacter),
            ("com.adobe.Photoshop", .slowPerCharacter),
            ("com.adobe.acrobat", .slowPerCharacter),
            ("com.microsoft.Word", .normal),
            ("com.apple.TextEdit", .normal),
            ("", .normal),
            (nil, .normal),
        ]

        var failures = 0
        for (bundleID, expected) in cases {
            let actual = InjectionStrategy.forBundleID(bundleID)
            guard actual == expected else {
                print("FAIL \(bundleID ?? "nil"): \(actual) != \(expected)")
                failures += 1
                continue
            }
        }
        return failures
    }

    static func capFailures() -> Int {
        let cases: [(InjectionStrategy, Int, Int, InjectionStrategy)] = [
            (.perCharacter, 3, 4, .perCharacter),
            (.perCharacter, 10, 11, .normal),
            (.slowPerCharacter, 2, 2, .slowPerCharacter),
            (.slowPerCharacter, 3, 3, .normal),
            (.normal, 100, 100, .normal),
            (.selectThenRetype, 100, 100, .selectThenRetype),
            (.selectChangedTail, 100, 100, .selectChangedTail),
        ]

        var failures = 0
        for (strategy, backspaces, characters, expected) in cases {
            let actual = InjectionStrategy.effective(
                strategy,
                backspaces: backspaces,
                characters: characters
            )
            guard actual == expected else {
                print("FAIL cap \(strategy) \(backspaces)+\(characters): \(actual) != \(expected)")
                failures += 1
                continue
            }
        }
        return failures
    }

    static func editFailures() -> Int {
        let cases: [(InjectionStrategy, Int, String, Int, Int, String)] = [
            (.normal, 3, "viê", 2, 1, "ê"),
            (.perCharacter, 3, "việ", 2, 1, "ệ"),
            (.slowPerCharacter, 1, "đ", 0, 1, "đ"),
            (.normal, 3, "text", 1, 2, "ext"),
            (.selectThenRetype, 3, "viê", 2, 3, "viê"),
            (.selectChangedTail, 3, "viê", 2, 1, "ê"),
            (.selectChangedTail, 4, "việt", 2, 2, "ệt"),
            (.selectChangedTail, 2, "đ", 0, 2, "đ"),
            (.selectChangedTail, 3, "ab\u{301}\u{323}c", 2, 2, "b\u{301}\u{323}c"),
            // A decomposed expansion: the kept `a` and its accent are one character.
            (.normal, 2, "a\u{301}bc", 1, 2, "a\u{301}bc"),
            (.perCharacter, 3, "ab\u{301}\u{323}c", 2, 2, "b\u{301}\u{323}c"),
        ]

        var failures = 0
        for (strategy, backspaces, text, kept, expectedBackspaces, expectedText) in cases {
            let edit = InjectionStrategy.edit(strategy, backspaces: backspaces, text: text, kept: kept)
            // String equality ignores NFC/NFD; the injected scalars must match exactly.
            guard edit.backspaces == expectedBackspaces,
                  Array(edit.text.unicodeScalars) == Array(expectedText.unicodeScalars) else {
                print("FAIL edit \(strategy) \(backspaces) \(text) \(kept): \(edit) != \(expectedBackspaces) \(expectedText)")
                failures += 1
                continue
            }
        }
        return failures
    }

    static func budgetFailures() -> Int {
        let ids = [
            "com.apple.TextEdit",
            "com.google.Chrome",
            "com.apple.Terminal",
            "com.adobe.Photoshop",
        ]
        let count = 100_000
        let started = Date()
        var sink = 0
        for index in 0..<count {
            let strategy = InjectionStrategy.forBundleID(ids[index % ids.count])
            let effective = InjectionStrategy.effective(
                strategy,
                backspaces: 3,
                characters: 4
            )
            sink += effective == .normal ? 1 : 0
        }
        let perKeyMs = Date().timeIntervalSince(started) * 1000 / Double(count)
        if perKeyMs >= 1.0 {
            print("FAIL decision path: \(perKeyMs) ms per key")
            return 1
        }
        print("decision path: \(String(format: "%.6f", perKeyMs)) ms per key (sink \(sink))")
        return 0
    }

    // 2026-12-13-m-webkit-app-typing AC-004, AC-005: a WebKit app pauses before the text;
    // the apps with their own path keep it.
    static func webKitStrategyFailures() -> Int {
        let cases: [(String?, Bool, InjectionStrategy)] = [
            ("dev.tammai.agentfactory", true, .pauseBeforeText),
            ("dev.tammai.agentfactory", false, .normal),
            ("com.google.Chrome", true, .selectChangedTail),
            ("com.apple.Terminal", true, .perCharacter),
            ("com.adobe.Photoshop", true, .slowPerCharacter),
            ("com.microsoft.Word", false, .normal),
        ]
        var failures = 0
        for (bundleID, webKit, expected) in cases {
            let actual = InjectionStrategy.forBundleID(bundleID, webKit: webKit)
            if actual != expected {
                print("FAIL \(bundleID ?? "nil") webKit \(webKit): \(actual) != \(expected)")
                failures += 1
            }
        }
        if InjectionStrategy.pauseBeforeText.delayMilliseconds != 15 {
            print("FAIL the WebKit pause is \(InjectionStrategy.pauseBeforeText.delayMilliseconds) ms")
            failures += 1
        }
        for long in [1, 8, 30] where InjectionStrategy.effective(.pauseBeforeText, backspaces: long, characters: long) != .pauseBeforeText {
            print("FAIL a \(long)-letter replacement drops the WebKit pause")
            failures += 1
        }
        return failures
    }

    // 2026-12-18-m-unbundled-webkit-typing AC-003: an app with no bundle ID pauses before the text
    // when it is a WebKit app, and keeps the plain path otherwise.
    static func unbundledStrategyFailures() -> Int {
        let cases: [(String?, Bool, InjectionStrategy)] = [
            (nil, true, .pauseBeforeText),
            ("", true, .pauseBeforeText),
            (nil, false, .normal),
            ("", false, .normal),
        ]
        var failures = 0
        for (bundleID, webKit, expected) in cases {
            let actual = InjectionStrategy.forBundleID(bundleID, webKit: webKit)
            if actual != expected {
                print("FAIL \(bundleID.map { "\"\($0)\"" } ?? "nil") webKit \(webKit): \(actual) != \(expected)")
                failures += 1
            }
        }
        return failures
    }
}
