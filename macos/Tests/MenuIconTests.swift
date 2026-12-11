import AppKit

@main
struct MenuIconTests {
    static func main() {
        var failures = 0
        failures += badgeFailures()
        failures += badgeFileFailures()
        failures += titleFailures()
        failures += settingFailures()
        failures += contentFailures()
        failures += observationFailures()
        failures += blockedFailures()
        failures += menuSnapshotFailures()
        if failures > 0 {
            exit(1)
        }
        print("menu icon tests: all cases pass")
    }

    static func check(_ ok: Bool, _ message: String) -> Int {
        if ok {
            return 0
        }
        print("FAIL \(message)")
        return 1
    }

    static let badgeFiles: [StatusMark.Badge: String] = [
        .english: "macos/Assets/rustkey-badge-en.svg",
        .vietnamese: "macos/Assets/rustkey-badge-vi.svg",
        .blocked: "macos/Assets/rustkey-badge-blocked.svg",
    ]

    static func loadedBadges() -> [StatusMark.Badge: NSImage] {
        badgeFiles.compactMapValues { StatusMark.load(from: URL(fileURLWithPath: $0)) }
    }

    static func badgeFailures() -> Int {
        var failures = 0
        for (badge, path) in badgeFiles {
            guard let image = StatusMark.load(from: URL(fileURLWithPath: path)) else {
                failures += check(false, "the \(badge) badge did not load")
                continue
            }
            failures += check(image.isTemplate, "the \(badge) badge is not a template")
            failures += check(
                image.size.height == 12 && abs(image.size.width - 12 * 1233.839 / 400) < 0.01,
                "the \(badge) badge is \(image.size)"
            )
        }
        failures += check(
            StatusMark.Badge.allCases.map(\.resource) == ["StatusBadge-en", "StatusBadge-vi", "StatusBadge-blocked"],
            "the badges' bundle names are \(StatusMark.Badge.allCases.map(\.resource))"
        )
        failures += check(
            StatusMark.load(from: URL(fileURLWithPath: "macos/Assets/missing.svg")) == nil,
            "a missing file loaded"
        )
        return failures
    }

    static func count(_ needle: String, in text: String) -> Int {
        text.components(separatedBy: needle).count - 1
    }

    // A template is tinted by alpha alone: a white letter would vanish into the box.
    static func badgeFileFailures() -> Int {
        var failures = 0
        for (badge, path) in badgeFiles {
            guard let text = try? String(contentsOfFile: path, encoding: .utf8) else {
                failures += check(false, "the \(badge) badge file is missing")
                continue
            }
            failures += check(!text.contains("opacity"), "the \(badge) badge is not solid")
            let paths = count("<path ", in: text)
            failures += check(paths == 2, "the \(badge) badge has \(paths) paths")
            failures += check(
                count("fill-rule=\"evenodd\"", in: text) == paths,
                "the \(badge) badge's letters are not holes"
            )
            failures += check(
                count("fill=\"#000000\"", in: text) == paths && !text.uppercased().contains("#FFFFFF"),
                "the \(badge) badge is not all black"
            )
        }
        return failures
    }

    static func titleFailures() -> Int {
        var failures = 0
        failures += check(StatusMark.title(for: .vietnamese) == "VI", "the Vietnamese title")
        failures += check(StatusMark.title(for: .english) == "EN", "the English title")
        failures += check(
            AppState.statusAccessibilityLabel(for: .english) == "Rustkey: English"
                && AppState.statusAccessibilityLabel(for: .vietnamese) == "Rustkey: Vietnamese",
            "the accessibility label lost the language"
        )
        // AC-009
        failures += check(
            StatusMark.accessibilityLabel(for: .vietnamese, block: .secureInput) == "Rustkey: Secure Input is on"
                && StatusMark.accessibilityLabel(for: .english, block: .secureInput) == "Rustkey: Secure Input is on",
            "the spoken label does not name Secure Input"
        )
        failures += check(
            StatusMark.accessibilityLabel(for: .vietnamese, block: .accessibility) == "Rustkey: needs Accessibility access",
            "the spoken label does not name the missing permission"
        )
        failures += check(
            StatusMark.accessibilityLabel(for: .english, block: nil) == "Rustkey: English",
            "the spoken label lost the language when nothing blocks typing"
        )
        return failures
    }

    static func freshSuite() -> String {
        "dev.rustkey.badge-tests.\(UUID().uuidString)"
    }

    static func settingFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let suite = freshSuite()
        let corruptSuite = freshSuite()
        defer {
            UserDefaults().removePersistentDomain(forName: suite)
            UserDefaults().removePersistentDomain(forName: corruptSuite)
        }
        // Each launch opens the suite anew, as the app does at start-up.
        let first = AppState(defaults: UserDefaults(suiteName: suite)!)
        failures += check(first.showMark, "the badge is hidden on a fresh install")
        first.setShowMark(false)
        let second = AppState(defaults: UserDefaults(suiteName: suite)!)
        failures += check(!second.showMark, "hiding the badge was not remembered")
        second.setShowMark(true)
        failures += check(
            AppState(defaults: UserDefaults(suiteName: suite)!).showMark,
            "showing the badge again was not remembered"
        )
        let corrupt = UserDefaults(suiteName: corruptSuite)!
        corrupt.set("bogus", forKey: "rustkey.showMark")
        failures += check(AppState(defaults: corrupt).showMark, "a corrupt value did not fall back to the badge")
        return failures
    }

    static func contentFailures() -> Int {
        var failures = 0
        let badges = loadedBadges()
        for (mode, badge) in [(InputMode.english, StatusMark.Badge.english), (.vietnamese, .vietnamese)] {
            switch StatusMark.content(for: mode, badges: badges, showBadge: true) {
            case .image(let image):
                failures += check(image === badges[badge], "\(mode) does not show the \(badge) badge")
            case .title(let title):
                failures += check(false, "the badge is on but \(mode) shows \(title)")
            }
        }
        if case .title("EN") = StatusMark.content(for: .english, badges: badges, showBadge: false) {
        } else {
            failures += check(false, "the badge is off but the item is not the text EN")
        }
        var missing = badges
        missing[.vietnamese] = nil
        if case .title("VI") = StatusMark.content(for: .vietnamese, badges: missing, showBadge: true) {
        } else {
            failures += check(false, "a missing badge is not the text VI")
        }
        return failures
    }

    // AC-008: the mark follows the block on each refresh, as the menu bar's timer drives it.
    static func observationFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let suite = freshSuite()
        defer { UserDefaults().removePersistentDomain(forName: suite) }
        let state = AppState(defaults: UserDefaults(suiteName: suite)!)
        let badges = loadedBadges()
        var trusted = true
        var secure = false
        let monitor = TypingBlockMonitor(trusted: { trusted }, secure: { secure }, holder: { nil })
        var last: StatusMark.Shown?
        let observer = StatusMark.contents(of: state, blocks: monitor.$block.eraseToAnyPublisher(), badges: badges)
            .sink { last = $0 }
        defer { observer.cancel() }

        func shows(_ badge: StatusMark.Badge) -> Bool {
            if case .image(let image) = last?.content { return image === badges[badge] }
            return false
        }

        state.setMode(.vietnamese)
        failures += check(shows(.vietnamese) && last?.mode == .vietnamese, "switching to Vietnamese did not show the VI badge")
        state.setMode(.english)
        failures += check(shows(.english) && last?.mode == .english, "switching to English did not show the EN badge")
        state.setShowMark(false)
        if case .title("EN") = last?.content {
        } else {
            failures += check(false, "turning the badge off did not show the text EN")
        }
        state.setShowMark(true)

        secure = true
        monitor.refresh()
        failures += check(shows(.blocked) && last?.block == .secureInput, "Secure Input did not show the ! badge")
        secure = false
        monitor.refresh()
        failures += check(shows(.english) && last?.block == nil, "releasing Secure Input did not bring back the EN badge")

        trusted = false
        monitor.refresh()
        failures += check(shows(.blocked) && last?.block == .accessibility, "a missing permission did not show the ! badge")
        secure = true
        monitor.refresh()
        failures += check(last?.block == .accessibility, "Secure Input hid the missing permission")
        trusted = true
        secure = false
        monitor.refresh()
        failures += check(shows(.english) && last?.block == nil, "granting the permission did not bring back the EN badge")

        trusted = false
        let fresh = TypingBlockMonitor(trusted: { trusted }, secure: { secure }, holder: { nil })
        failures += check(fresh.block == .accessibility, "a new install without the permission did not start blocked")
        return failures
    }

    // AC-012: Terminal lets go of Secure Input when Rustkey's menu takes focus, so the
    // menu explains what the last refresh saw.
    static func menuSnapshotFailures() -> Int {
        var failures = 0
        var secure = true
        var holder: String? = "Terminal"
        let monitor = TypingBlockMonitor(trusted: { true }, secure: { secure }, holder: { holder })
        monitor.refresh()
        secure = false
        holder = nil
        let notice = monitor.secureNotice()
        failures += check(
            notice?.title == "Secure Input is on in Terminal",
            "the menu lost the holder the last refresh saw: \(notice?.title ?? "no notice")"
        )
        monitor.refresh()
        failures += check(monitor.secureNotice() == nil, "a notice stayed after Secure Input ended")

        secure = true
        holder = "iTerm2"
        let live = monitor.secureNotice()
        failures += check(
            live?.title == "Secure Input is on in iTerm2",
            "the menu missed Secure Input still on when it opened: \(live?.title ?? "no notice")"
        )

        // The once-a-second refresh keeps running while the menu is open, when Terminal has
        // let go only because the menu took focus: it keeps the last reading until the menu closes.
        secure = true
        holder = "Terminal"
        monitor.refresh()
        monitor.menuOpened()
        secure = false
        holder = nil
        monitor.refresh()
        failures += check(monitor.block == .secureInput, "a refresh while the menu is open dropped the ! mark")
        failures += check(
            monitor.secureNotice()?.title == "Secure Input is on in Terminal",
            "a refresh while the menu is open lost the holder: \(monitor.secureNotice()?.title ?? "no notice")"
        )
        monitor.menuClosed()
        failures += check(monitor.block == nil, "closing the menu didn't read Secure Input again")
        monitor.refresh()
        failures += check(monitor.block == nil && monitor.secureNotice() == nil, "the refresh stopped after the menu closed")
        return failures
    }

    // AC-007
    static func blockedFailures() -> Int {
        var failures = 0
        let badges = loadedBadges()
        for mode in [InputMode.vietnamese, .english] {
            for block in [TypingBlock.accessibility, .secureInput] {
                for showBadge in [true, false] {
                    if case .image(let image) = StatusMark.content(for: mode, badges: badges, showBadge: showBadge, block: block) {
                        failures += check(image === badges[.blocked], "\(mode) \(block) shows another badge")
                    } else {
                        failures += check(false, "\(mode) \(block) with the badge \(showBadge ? "on" : "off") is not the ! badge")
                    }
                }
            }
        }
        var missing = badges
        missing[.blocked] = nil
        if case .title("! VI") = StatusMark.content(for: .vietnamese, badges: missing, showBadge: true, block: .secureInput) {
        } else {
            failures += check(false, "a missing ! badge is not the text ! VI")
        }
        if case .title("! EN") = StatusMark.content(for: .english, badges: missing, showBadge: false, block: .accessibility) {
        } else {
            failures += check(false, "a missing ! badge is not the text ! EN")
        }
        failures += check(TypingBlock.current(trusted: false, secure: false) == .accessibility, "no permission is not a block")
        failures += check(TypingBlock.current(trusted: false, secure: true) == .accessibility, "the permission does not come first")
        failures += check(TypingBlock.current(trusted: true, secure: true) == .secureInput, "Secure Input is not a block")
        failures += check(TypingBlock.current(trusted: true, secure: false) == nil, "nothing wrong is a block")
        return failures
    }
}
