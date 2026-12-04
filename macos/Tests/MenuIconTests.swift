import AppKit

@main
struct MenuIconTests {
    static func main() {
        var failures = 0
        failures += markFailures()
        failures += titleFailures()
        failures += settingFailures()
        failures += contentFailures()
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

    static func markFailures() -> Int {
        var failures = 0
        let url = URL(fileURLWithPath: "macos/Assets/rustkey-rk-mark.svg")
        guard let mark = StatusMark.load(from: url) else {
            print("FAIL the RK mark did not load")
            return 1
        }
        failures += check(mark.size.height == 12, "the mark is \(mark.size.height) pt high")
        let ratio = mark.size.width / mark.size.height
        failures += check(abs(ratio - 512.0 / 304.0) < 0.01, "the mark's aspect ratio is \(ratio)")
        failures += check(
            StatusMark.load(from: URL(fileURLWithPath: "macos/Assets/missing.svg")) == nil,
            "a missing file loaded"
        )
        return failures
    }

    static func titleFailures() -> Int {
        var failures = 0
        let font = NSFont.menuBarFont(ofSize: 0)
        let traits = StatusMark.font.fontDescriptor.object(forKey: .traits) as? [NSFontDescriptor.TraitKey: Any]
        let weight = (traits?[.weight] as? NSNumber)?.doubleValue ?? 0
        failures += check(
            abs(weight - Double(NSFont.Weight.semibold.rawValue)) < 0.01 && StatusMark.font.pointSize == font.pointSize,
            "the title is not semibold at the menu bar size (weight \(weight))"
        )

        let markSize = NSSize(width: 12 * 512 / 304, height: 12)
        let layout = StatusMark.layout(markSize: markSize, text: "VI")
        failures += check(
            abs(layout.markRect.midY - (layout.baseline + StatusMark.font.capHeight / 2)) < 0.01,
            "the mark is not centred on the capitals"
        )
        failures += check(layout.markRect.minY >= 0, "the mark is cut off at the bottom")
        failures += check(layout.textOrigin.x > layout.markRect.maxX, "the text overlaps the mark")
        failures += check(
            layout.size.width >= layout.textOrigin.x + ("VI" as NSString).size(withAttributes: [.font: StatusMark.font]).width
                && layout.size.height >= layout.markRect.maxY
                && layout.size.height <= NSStatusBar.system.thickness,
            "the image is \(layout.size)"
        )

        if let mark = StatusMark.load(from: URL(fileURLWithPath: "macos/Assets/rustkey-rk-mark.svg")) {
            let image = StatusMark.image(for: .english, mark: mark)
            failures += check(image.isTemplate, "the status image is not a template")
            failures += check(image.size == StatusMark.layout(markSize: mark.size, text: "EN").size, "the status image size")
        } else {
            failures += check(false, "the mark did not load for the status image")
        }

        failures += check(StatusMark.title(for: .vietnamese) == "VI", "the Vietnamese title")
        failures += check(StatusMark.title(for: .english) == "EN", "the English title")
        failures += check(
            AppState.statusAccessibilityLabel(for: .english) == "Rustkey: English"
                && AppState.statusAccessibilityLabel(for: .vietnamese) == "Rustkey: Vietnamese",
            "the accessibility label lost the language"
        )
        return failures
    }

    static func freshSuite() -> String {
        "dev.rustkey.mark-tests.\(UUID().uuidString)"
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
        failures += check(first.showMark, "the mark is hidden on a fresh install")
        first.setShowMark(false)
        let second = AppState(defaults: UserDefaults(suiteName: suite)!)
        failures += check(!second.showMark, "hiding the mark was not remembered")
        second.setShowMark(true)
        failures += check(
            AppState(defaults: UserDefaults(suiteName: suite)!).showMark,
            "showing the mark again was not remembered"
        )
        let corrupt = UserDefaults(suiteName: corruptSuite)!
        corrupt.set("bogus", forKey: "rustkey.showMark")
        failures += check(AppState(defaults: corrupt).showMark, "a corrupt value did not fall back to shown")
        return failures
    }

    static func contentFailures() -> Int {
        var failures = 0
        guard let mark = StatusMark.load(from: URL(fileURLWithPath: "macos/Assets/rustkey-rk-mark.svg")) else {
            print("FAIL the mark did not load")
            return 1
        }
        switch StatusMark.content(for: .vietnamese, mark: mark, showMark: true) {
        case .image(let image):
            failures += check(image.isTemplate, "the shown mark is not the template status image")
        case .title(let title):
            failures += check(false, "the mark is on but the item shows \(title)")
        }
        if case .title("EN") = StatusMark.content(for: .english, mark: mark, showMark: false) {
        } else {
            failures += check(false, "the mark is off but the item is not the text EN")
        }
        if case .title("VI") = StatusMark.content(for: .vietnamese, mark: nil, showMark: true) {
        } else {
            failures += check(false, "a missing mark is not the text VI")
        }
        return failures
    }
}
