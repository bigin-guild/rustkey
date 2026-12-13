import CoreGraphics
import Foundation

@main
struct TextInjectorTests {
    struct Posted: Equatable, CustomStringConvertible {
        let key: CGKeyCode
        let down: Bool
        let flags: CGEventFlags
        let text: String

        var description: String {
            "\(key)\(down ? "↓" : "↑")[\(flags.rawValue)]\(text.isEmpty ? "" : "\"\(text)\"")"
        }

        static func == (a: Posted, b: Posted) -> Bool {
            a.key == b.key && a.down == b.down && a.flags == b.flags && a.text == b.text
        }
    }

    static let modifiers: CGEventFlags = [.maskShift, .maskAlternate, .maskCommand, .maskControl]
    static let left: CGKeyCode = 0x7B

    static func main() {
        var failures = 0
        failures += chromiumFailures()
        failures += webKitPauseFailures()
        if failures > 0 {
            exit(1)
        }
        print("injector tests: all cases pass")
    }

    static func posted(_ strategy: InjectionStrategy, backspaces: Int, text: String, kept: Int) -> [Posted] {
        var events: [Posted] = []
        let injector = TextInjector(post: { event, _ in
            var length = 0
            var units = [UniChar](repeating: 0, count: 32)
            event.keyboardGetUnicodeString(maxStringLength: 32, actualStringLength: &length, unicodeString: &units)
            let key = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
            events.append(Posted(
                key: key,
                down: event.type == .keyDown,
                flags: event.flags.intersection(modifiers),
                // Only the text events carry the replacement; an arrow's own character is noise.
                text: key == 0 ? String(utf16CodeUnits: units, count: length) : ""
            ))
        })
        _ = injector.replace(backspaces: backspaces, text: text, kept: kept, strategy: strategy, pid: 1)
        return events
    }

    static func select(_ flags: CGEventFlags, times: Int) -> [Posted] {
        (0..<times).flatMap { _ in
            [Posted(key: left, down: true, flags: flags, text: ""), Posted(key: left, down: false, flags: flags, text: "")]
        }
    }

    static func typed(_ text: String) -> [Posted] {
        [Posted(key: 0, down: true, flags: [], text: text), Posted(key: 0, down: false, flags: [], text: text)]
    }

    static func check(_ name: String, _ actual: [Posted], _ expected: [Posted]) -> Int {
        guard actual == expected else {
            print("FAIL \(name): \(actual) != \(expected)")
            return 1
        }
        return 0
    }

    // AC-006: on the tap, Chrome, Cốc Cốc and Edge select only the letters that change
    // (a Backspace would go to the address bar's suggestion); Spotlight selects the word.
    static func chromiumFailures() -> Int {
        var failures = 0
        for id in ["com.google.Chrome", "com.coccoc.CocCoc", "com.microsoft.edgemac"] {
            let strategy = InjectionStrategy.forBundleID(id)
            if strategy != .selectChangedTail {
                print("FAIL \(id)'s strategy is \(strategy)")
                failures += 1
            }
        }
        failures += check(
            "viê selects one letter and types ê",
            posted(.selectChangedTail, backspaces: 3, text: "viê", kept: 2),
            select(.maskShift, times: 1) + typed("ê")
        )
        failures += check(
            "việt selects two letters and types ệt",
            posted(.selectChangedTail, backspaces: 4, text: "việt", kept: 2),
            select(.maskShift, times: 2) + typed("ệt")
        )
        failures += check(
            "đ keeps nothing and selects both letters",
            posted(.selectChangedTail, backspaces: 2, text: "đ", kept: 0),
            select(.maskShift, times: 2) + typed("đ")
        )
        failures += check(
            "a word with nothing to remove types only",
            posted(.selectChangedTail, backspaces: 0, text: "a", kept: 0),
            typed("a")
        )
        failures += check(
            "Spotlight selects the word once and retypes it",
            posted(.selectThenRetype, backspaces: 5, text: "tiếng", kept: 2),
            select([.maskShift, .maskAlternate], times: 1) + typed("tiếng")
        )
        return failures
    }

    /// Each event with the milliseconds since the replacement began.
    static func timed(_ strategy: InjectionStrategy, backspaces: Int, text: String) -> [(key: CGKeyCode, down: Bool, ms: Double)] {
        var events: [(key: CGKeyCode, down: Bool, ms: Double)] = []
        let start = DispatchTime.now().uptimeNanoseconds
        let injector = TextInjector(post: { event, _ in
            let ms = Double(DispatchTime.now().uptimeNanoseconds - start) / 1_000_000
            events.append((CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode)), event.type == .keyDown, ms))
        })
        _ = injector.replace(backspaces: backspaces, text: text, kept: 0, strategy: strategy, pid: 1)
        return events
    }

    // 2026-12-13-m-webkit-app-typing AC-004: WebKit gets the backspaces, one 15 ms wait, then the text.
    static func webKitPauseFailures() -> Int {
        var failures = 0
        failures += check(
            "ệt over two letters posts two backspaces then the text",
            posted(.pauseBeforeText, backspaces: 2, text: "ệt", kept: 0),
            [Posted(key: 0x33, down: true, flags: [], text: ""), Posted(key: 0x33, down: false, flags: [], text: ""),
             Posted(key: 0x33, down: true, flags: [], text: ""), Posted(key: 0x33, down: false, flags: [], text: "")] + typed("ệt")
        )
        let events = timed(.pauseBeforeText, backspaces: 2, text: "ệt")
        if events.count == 6 {
            let lastBackspace = events[3].ms
            let text = events[4].ms
            if text - lastBackspace < 15 {
                print("FAIL the text came \(text - lastBackspace) ms after the backspaces")
                failures += 1
            }
            if events[2].ms - events[1].ms >= 15 || lastBackspace >= 15 {
                print("FAIL a wait between the backspaces: \(events.map(\.ms))")
                failures += 1
            }
            if events[5].ms - text >= 15 {
                print("FAIL a wait after the text: \(events.map(\.ms))")
                failures += 1
            }
        } else {
            print("FAIL \(events.count) events")
            failures += 1
        }
        let plain = timed(.pauseBeforeText, backspaces: 0, text: "a")
        if plain.last.map({ $0.ms >= 15 }) ?? true {
            print("FAIL a letter with nothing to remove waited: \(plain.map(\.ms))")
            failures += 1
        }
        let normal = timed(.normal, backspaces: 2, text: "ệt")
        if normal.last.map({ $0.ms >= 15 }) ?? true {
            print("FAIL the plain path waited: \(normal.map(\.ms))")
            failures += 1
        }
        return failures
    }
}
