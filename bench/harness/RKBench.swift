// RKBench: types a corpus into its own text view by posting key events at the
// HID level, the path a real keyboard takes through every input method's event
// tap or InputMethodKit session, and records when the visible text changes.
//
//   RKBench --target rustkey|builtin|evkey|openkey --check-only
//   RKBench --target T --mode probe
//   RKBench --target T --mode latency|human|burst --corpus file.tsv [--corpus …] --out DIR
//
// probe: types `vieetj dduwowngf ` and requires `việt đường`, so an app that
// ignores the posted keys (or sits in English mode) is caught before anything
// is measured. latency: one key at a time, each settled (or timed out) before
// the next. human / burst: a key every 120 ms / 15 ms on a fixed clock, for
// CPU, memory and accuracy; no latency is read from them.
//
// Writes DIR/<mode>-typed.txt, DIR/<mode>-expected.txt and, for latency,
// DIR/latency.csv and DIR/changes.csv; prints `metric,value` lines on stdout.
// Exit codes: 0 done, 1 preflight refused, 2 usage, 3 aborted (focus lost or
// Esc), 4 the app under test didn't type the probe.
//
// Keys go to whichever app is frontmost, so before every key RKBench checks
// that it is the frontmost app and its window is key, and it stops when it
// resigns active or key. Esc stops a run.

import AppKit
import Carbon

enum Mode: String {
    case probe, latency, human, burst

    /// Seconds between keys on the fixed clock; probe and latency pace themselves.
    var interval: Double? {
        switch self {
        case .probe, .latency: return nil
        case .human: return 0.120
        case .burst: return 0.015
        }
    }
}

struct Options {
    var target: Target
    var mode: Mode
    var corpora: [String]
    var out: String
    var checkOnly: Bool
}

struct Row {
    let keys: String
    let expected: String
}

let probeRows = [Row(keys: "vieetj", expected: "việt"), Row(keys: "dduwowngf", expected: "đường")]
/// Pause after a key settles before the next one, so each key's changes are its own.
let pacingGap = 0.050
/// Countdown before the first key, to take hands off the keyboard.
let countdown = 3.0
let shiftKeycode: CGKeyCode = 56

// US ANSI virtual keycodes (Carbon `kVK_ANSI_*`), the same table as rust/bench.
let keycodes: [Character: CGKeyCode] = [
    "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9,
    "b": 11, "q": 12, "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "1": 18, "2": 19,
    "3": 20, "4": 21, "6": 22, "5": 23, "9": 25, "7": 26, "8": 28, "0": 29, "o": 31,
    "u": 32, "i": 34, "p": 35, "l": 37, "j": 38, "k": 40, ",": 43, "n": 45, "m": 46,
    ".": 47, " ": 49,
]

func fail(_ message: String, code: Int32) -> Never {
    FileHandle.standardError.write(Data("RKBench: \(message)\n".utf8))
    exit(code)
}

func parseOptions(_ args: [String]) -> Options {
    var target: Target?
    var mode: Mode?
    var corpora: [String] = []
    var out: String?
    var checkOnly = false
    var index = 0
    while index < args.count {
        let arg = args[index]
        if arg == "--check-only" {
            checkOnly = true
            index += 1
            continue
        }
        guard index + 1 < args.count else { fail("\(arg) needs a value", code: 2) }
        let value = args[index + 1]
        switch arg {
        case "--target":
            guard let t = Target(rawValue: value) else { fail("unknown target \(value)", code: 2) }
            target = t
        case "--mode":
            guard let m = Mode(rawValue: value) else { fail("unknown mode \(value)", code: 2) }
            mode = m
        case "--corpus": corpora.append(value)
        case "--out": out = value
        default: fail("unknown argument \(arg)", code: 2)
        }
        index += 2
    }
    guard let target else { fail("give --target rustkey|builtin|evkey|openkey", code: 2) }
    if checkOnly || mode == .probe {
        return Options(target: target, mode: mode ?? .probe, corpora: [], out: out ?? "", checkOnly: checkOnly)
    }
    guard let mode, let out, !corpora.isEmpty else {
        fail("usage: RKBench --target T --mode probe|latency|human|burst [--corpus file.tsv --out DIR]", code: 2)
    }
    return Options(target: target, mode: mode, corpora: corpora, out: out, checkOnly: false)
}

func loadRows(_ path: String) -> [Row] {
    guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { fail("cannot read \(path)", code: 2) }
    var rows: [Row] = []
    for (number, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
        if line.hasPrefix("#") || line.trimmingCharacters(in: .whitespaces).isEmpty { continue }
        let cells = line.split(separator: "\t", maxSplits: 1)
        guard cells.count == 2 else { fail("\(path):\(number + 1): expected keys<TAB>expected", code: 2) }
        let keys = String(cells[0])
        if let bad = keys.first(where: { keycodes[Character($0.lowercased())] == nil }) {
            fail("\(path):\(number + 1): no key for \(bad)", code: 2)
        }
        rows.append(Row(keys: keys, expected: String(cells[1])))
    }
    return rows
}

/// This process's user plus system CPU time, all threads, in milliseconds.
func ownCPUms() -> Double {
    var usage = rusage()
    getrusage(RUSAGE_SELF, &usage)
    func ms(_ t: timeval) -> Double { Double(t.tv_sec) * 1000 + Double(t.tv_usec) / 1000 }
    return ms(usage.ru_utime) + ms(usage.ru_stime)
}

// MARK: - What preflight looks at

func runningIMEs() -> [String] {
    let me = ProcessInfo.processInfo.processIdentifier
    var found: [String] = []
    for app in NSWorkspace.shared.runningApplications where app.processIdentifier != me {
        let names = [app.localizedName ?? "", app.bundleIdentifier ?? ""].map { $0.lowercased() }
        for target in [Target.rustkey, .evkey, .openkey] where names.contains(where: { $0.contains(target.rawValue) }) {
            if !found.contains(target.rawValue) { found.append(target.rawValue) }
        }
    }
    return found
}

func currentInputSourceID() -> String {
    let source = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
    guard let raw = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return "unknown" }
    return Unmanaged<CFString>.fromOpaque(raw).takeUnretainedValue() as String
}

// MARK: - The run

final class Bench: NSObject, NSApplicationDelegate, NSTextStorageDelegate {
    let options: Options
    var rows: [Row] = []
    var window: NSWindow!
    var textView: NSTextView!

    private let lock = NSLock()
    private var changes: [Double] = []
    private var active = false
    private var focused = false

    init(options: Options) {
        self.options = options
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let problems = preflight(
            target: options.target,
            trusted: AXIsProcessTrusted(),
            runningIMEs: runningIMEs(),
            inputSourceID: currentInputSourceID()
        )
        if !problems.isEmpty {
            for problem in problems {
                FileHandle.standardError.write(Data("RKBench: \(describe(problem))\n".utf8))
            }
            exit(1)
        }
        if options.checkOnly {
            print("preflight,ok")
            exit(0)
        }
        rows = options.mode == .probe ? probeRows : options.corpora.flatMap(loadRows)
        if !options.out.isEmpty {
            try? FileManager.default.createDirectory(atPath: options.out, withIntermediateDirectories: true)
        }
        makeWindow()

        let center = NotificationCenter.default
        center.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.stop("RKBench lost focus; no key is posted to another app")
        }
        center.addObserver(forName: NSWindow.didResignKeyNotification, object: window, queue: .main) { [weak self] _ in
            self?.stop("RKBench's window stopped being the key window; no key is posted to another app")
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            if app?.processIdentifier != ProcessInfo.processInfo.processIdentifier {
                self?.stop("another app became active; no key is posted to it")
            }
        }
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { self?.stop("stopped with Esc") }
            return event
        }
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + countdown) { [self] in
            guard NSApp.isActive, window.isKeyWindow, window.firstResponder === textView else {
                fail("RKBench must be the active app with its text view focused; nothing was typed", code: 3)
            }
            lock.lock()
            active = true
            focused = true
            lock.unlock()
            Thread.detachNewThread { [self] in drive() }
        }
    }

    private func makeWindow() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 720, height: 420),
                          styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "RKBench · \(options.target.rawValue) · \(options.mode.rawValue): hands off the keyboard (Esc stops)"
        let scroll = NSTextView.scrollableTextView()
        textView = (scroll.documentView as! NSTextView)
        // Nothing of the system's may change the typed text on its own.
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextCompletionEnabled = false
        textView.isAutomaticLinkDetectionEnabled = false
        textView.smartInsertDeleteEnabled = false
        textView.isRichText = false
        textView.font = NSFont.systemFont(ofSize: 15)
        textView.textStorage?.delegate = self
        window.contentView = scroll
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(textView)
    }

    // Committed and marked text both live in the text storage, so this sees
    // an event-tap IME's backspaces and retyping and an IMK session's marked text.
    func textStorage(_ textStorage: NSTextStorage, didProcessEditing editedMask: NSTextStorageEditActions,
                     range editedRange: NSRange, changeInLength delta: Int) {
        guard editedMask.contains(.editedCharacters) else { return }
        let now = CACurrentMediaTime()
        lock.lock()
        changes.append(now)
        lock.unlock()
    }

    private func stop(_ reason: String) {
        lock.lock()
        let wasActive = active
        active = false
        focused = false
        lock.unlock()
        if wasActive { fail(reason, code: 3) }
    }

    /// Safe to post: the run is on, the window is key (kept by the observers
    /// above) and RKBench is the frontmost app.
    private func mayPost() -> Bool {
        lock.lock()
        let ok = active && focused
        lock.unlock()
        guard ok else { return false }
        // NSWorkspace is read on the main thread, where it is kept current.
        return DispatchQueue.main.sync {
            NSWorkspace.shared.frontmostApplication?.processIdentifier == ProcessInfo.processInfo.processIdentifier
        }
    }

    private func lastChange() -> Double? {
        lock.lock()
        defer { lock.unlock() }
        return changes.last
    }

    /// Posts one key down and up, a capital inside a Shift press, as a keyboard
    /// sends it. RKBench's source leaves `eventSourceUserData` at 0: Rustkey
    /// skips events carrying its own marker, so a tagged post would never
    /// reach its engine.
    private func post(_ ch: Character, source: CGEventSource) {
        let code = keycodes[Character(ch.lowercased())]!
        let shifted = ch.isUppercase
        func send(_ key: CGKeyCode, down: Bool, flags: CGEventFlags) {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down) else { return }
            event.flags = flags
            event.post(tap: .cghidEventTap)
        }
        if shifted { send(shiftKeycode, down: true, flags: .maskShift) }
        send(code, down: true, flags: shifted ? .maskShift : [])
        send(code, down: false, flags: shifted ? .maskShift : [])
        if shifted { send(shiftKeycode, down: false, flags: []) }
    }

    private func drive() {
        guard let source = CGEventSource(stateID: .hidSystemState) else { fail("cannot make an event source", code: 3) }
        source.userData = 0
        let keys: [Character] = rows.flatMap { row -> [Character] in Array(row.keys) + [" "] }
        var posts: [Double] = []
        posts.reserveCapacity(keys.count)
        let cpuBefore = ownCPUms()
        let started = CACurrentMediaTime()

        for (index, ch) in keys.enumerated() {
            guard mayPost() else {
                stop("RKBench is no longer the frontmost app; no key is posted to another app")
                return
            }
            if let interval = options.mode.interval {
                let due = started + Double(index) * interval
                let wait = due - CACurrentMediaTime()
                if wait > 0 { Thread.sleep(forTimeInterval: wait) }
                guard mayPost() else {
                    stop("RKBench is no longer the frontmost app; no key is posted to another app")
                    return
                }
                posts.append(CACurrentMediaTime())
                post(ch, source: source)
            } else {
                let postedAt = CACurrentMediaTime()
                posts.append(postedAt)
                post(ch, source: source)
                waitToSettle(after: postedAt)
                Thread.sleep(forTimeInterval: pacingGap)
            }
        }
        let typing = CACurrentMediaTime() - started
        // Keys still being handled count; then the span closes.
        Thread.sleep(forTimeInterval: 1.0)
        let ended = CACurrentMediaTime()
        let cpu = ownCPUms() - cpuBefore
        DispatchQueue.main.async { [self] in
            finish(keys: keys, posts: posts, typing: typing, span: (started, ended), clientCPUms: cpu)
        }
    }

    private func waitToSettle(after postedAt: Double) {
        let quiet = 0.030, timeout = 0.300
        while true {
            Thread.sleep(forTimeInterval: 0.002)
            let now = CACurrentMediaTime()
            if let last = lastChange(), last >= postedAt {
                if now - last > quiet { return }
            } else if now - postedAt > timeout {
                return
            }
        }
    }

    private func finish(keys: [Character], posts: [Double], typing: Double, span: (Double, Double), clientCPUms: Double) {
        lock.lock()
        active = false
        let seen = changes
        lock.unlock()
        let typed = textView.string
        let expected = rows.map(\.expected).joined(separator: " ")

        if options.mode == .probe {
            let got = typed.trimmingCharacters(in: .whitespacesAndNewlines)
            // Case is left out: an app may capitalize the start of the text.
            guard got.lowercased() == expected.lowercased() else {
                fail("\(options.target.rawValue) typed \"\(got)\" for `vieetj dduwowngf`, expected \"\(expected)\": it ignores RKBench's posted keys or isn't in Vietnamese Telex mode", code: 4)
            }
            print("probe,ok")
            exit(0)
        }

        let mode = options.mode.rawValue
        write(typed + "\n", to: "\(mode)-typed.txt")
        write(expected + "\n", to: "\(mode)-expected.txt")
        print("keys,\(keys.count)")
        print("seconds,\(String(format: "%.3f", typing))")
        print("span_start,\(String(format: "%.3f", span.0))")
        print("span_end,\(String(format: "%.3f", span.1))")
        print("client_cpu_ms,\(String(format: "%.3f", clientCPUms))")

        guard options.mode == .latency else { exit(0) }
        let results = posts.map { settle(postedAt: $0, changes: seen) }
        var csv = "key,posted_s,latency_ms,timed_out\n"
        for ((ch, postedAt), result) in zip(zip(keys, posts), results) {
            let shown = ch == " " ? "space" : (ch == "," ? "comma" : String(ch))
            csv += "\(shown),\(String(format: "%.6f", postedAt)),\(result.latency.map { String(format: "%.3f", $0 * 1000) } ?? ""),\(result.timedOut ? 1 : 0)\n"
        }
        write(csv, to: "latency.csv")
        write("changed_s\n" + seen.map { String(format: "%.6f", $0) }.joined(separator: "\n") + "\n", to: "changes.csv")
        let timeouts = results.filter(\.timedOut).count
        if timeouts * 2 > results.count {
            fail("\(timeouts) of \(results.count) keys changed nothing: \(options.target.rawValue) doesn't react to RKBench's posted keys", code: 4)
        }
        guard let stats = latencyStats(results) else { exit(4) }
        for (name, value) in [("p50", stats.p50), ("p90", stats.p90), ("p99", stats.p99), ("max", stats.max)] {
            print("latency_\(name)_ms,\(String(format: "%.3f", value * 1000))")
        }
        print("latency_timeouts,\(stats.timeouts)")
        exit(0)
    }

    private func write(_ text: String, to name: String) {
        let path = (options.out as NSString).appendingPathComponent(name)
        do {
            try text.write(toFile: path, atomically: true, encoding: .utf8)
        } catch {
            fail("cannot write \(path): \(error.localizedDescription)", code: 3)
        }
    }
}

@main
struct RKBenchMain {
    static func main() {
        let options = parseOptions(Array(CommandLine.arguments.dropFirst()))
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let bench = Bench(options: options)
        app.delegate = bench
        app.run()
    }
}
