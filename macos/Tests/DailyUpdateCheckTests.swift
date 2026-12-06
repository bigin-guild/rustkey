import Foundation

@main
struct DailyUpdateCheckTests {
    static var failures = 0
    static var domains: [String] = []

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func main() {
        offByDefault()
        checksOncePerDay()
        settingPersistsAndStops()
        menuOffersTheDownload()
        for name in domains {
            UserDefaults.standard.removePersistentDomain(forName: name)
        }
        if failures > 0 {
            exit(1)
        }
        print("daily update check tests: all cases pass")
    }

    static let day: TimeInterval = 24 * 60 * 60
    static let start = Date(timeIntervalSince1970: 2_000_000_000)

    // A Mac's preferences, a clock the test moves, and a fetch that records each request.
    final class Harness {
        let defaults: UserDefaults
        var now = DailyUpdateCheckTests.start
        var requests: [URLRequest] = []
        var pending: [(Data?, URLResponse?, Error?) -> Void] = []

        init() {
            let name = "dev.rustkey.daily-update-tests.\(UUID().uuidString)"
            DailyUpdateCheckTests.domains.append(name)
            defaults = UserDefaults(suiteName: name)!
            defaults.removePersistentDomain(forName: name)
        }

        func launch() -> UpdateChecker {
            UpdateChecker(installed: "0.1.0", defaults: defaults, now: { [unowned self] in self.now }) { [unowned self] request, done in
                self.requests.append(request)
                self.pending.append(done)
            }
        }

        func answer(_ status: Int, _ body: String) {
            let url = UpdateChecker.latestRelease
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            pending.removeFirst()(Data(body.utf8), response, nil)
        }
    }

    static func offByDefault() {
        let harness = Harness()
        let checker = harness.launch()
        expect(!checker.checksDaily, "the daily check is on by default")
        checker.checkIfDue()
        harness.now = start.addingTimeInterval(3 * day)
        checker.checkIfDue()
        expect(harness.requests.isEmpty, "a request was made with the daily check off: \(harness.requests.count)")
    }

    static func checksOncePerDay() {
        let harness = Harness()
        let checker = harness.launch()
        checker.setChecksDaily(true)
        expect(harness.requests.count == 1, "turning it on did not check at once: \(harness.requests.count)")
        harness.answer(500, "")

        for hours in [1.0, 12, 23.9] {
            harness.now = start.addingTimeInterval(hours * 60 * 60)
            checker.checkIfDue()
        }
        expect(harness.requests.count == 1, "a failed check was retried within a day: \(harness.requests.count)")

        harness.now = start.addingTimeInterval(day)
        checker.checkIfDue()
        expect(harness.requests.count == 2, "no check after a day: \(harness.requests.count)")
        harness.answer(200, #"{"tag_name": "v0.1.0"}"#)
        checker.checkIfDue()
        expect(harness.requests.count == 2, "two checks in one day")

        // A relaunch remembers when it last checked.
        harness.now = start.addingTimeInterval(day + 6 * 60 * 60)
        let relaunched = harness.launch()
        relaunched.checkIfDue()
        expect(harness.requests.count == 2, "a relaunch checked again within the day: \(harness.requests.count)")
        harness.now = start.addingTimeInterval(2 * day)
        relaunched.checkIfDue()
        expect(harness.requests.count == 3, "a relaunch did not check after a day: \(harness.requests.count)")
        expect(!relaunched.announcesResult, "an automatic check would be announced")
        harness.answer(200, #"{"tag_name": "v0.1.0"}"#)

        // A clock set ahead, then back, doesn't stop the daily check.
        let clock = Harness()
        let skewed = clock.launch()
        clock.now = start.addingTimeInterval(10 * day)
        skewed.setChecksDaily(true)
        clock.answer(200, #"{"tag_name": "v0.1.0"}"#)
        clock.now = start
        skewed.checkIfDue()
        expect(clock.requests.count == 1, "a check right after the clock went back: \(clock.requests.count)")
        clock.now = start.addingTimeInterval(day)
        skewed.checkIfDue()
        expect(clock.requests.count == 2, "no check a day after the clock went back: \(clock.requests.count)")
        clock.answer(200, #"{"tag_name": "v0.1.0"}"#)

        // A manual check counts as the day's check.
        let manual = Harness()
        let clicked = manual.launch()
        clicked.check()
        expect(clicked.announcesResult, "a check the user started isn't announced")
        manual.answer(200, #"{"tag_name": "v0.1.0"}"#)
        manual.now = start.addingTimeInterval(60 * 60)
        clicked.setChecksDaily(true)
        expect(manual.requests.count == 1, "turning it on after a manual check sent another: \(manual.requests.count)")

        // The automatic request is the manual one.
        let automatic = harness.requests[0]
        let byHand = manual.requests[0]
        expect(automatic.url == byHand.url, "URL: \(String(describing: automatic.url))")
        expect(automatic.httpMethod == byHand.httpMethod, "method: \(String(describing: automatic.httpMethod))")
        expect(automatic.allHTTPHeaderFields == byHand.allHTTPHeaderFields, "headers: \(String(describing: automatic.allHTTPHeaderFields))")
        expect(automatic.httpBody == nil && !automatic.httpShouldHandleCookies, "a body or cookies")
    }

    static func settingPersistsAndStops() {
        let harness = Harness()
        harness.launch().setChecksDaily(true)
        harness.answer(200, #"{"tag_name": "v0.1.0"}"#)
        let relaunched = harness.launch()
        expect(relaunched.checksDaily, "the daily check was not remembered")
        relaunched.setChecksDaily(false)
        harness.now = start.addingTimeInterval(5 * day)
        relaunched.checkIfDue()
        expect(harness.requests.count == 1, "a request after turning it off: \(harness.requests.count)")
        expect(!harness.launch().checksDaily, "turning it off was not remembered")
    }

    static func menuOffersTheDownload() {
        let harness = Harness()
        let checker = harness.launch()
        expect(UpdateNotice.menuItem(for: checker.status) == nil, "a menu item before any check")
        checker.check()
        harness.answer(200, #"{"tag_name": "v9.9.9"}"#)
        let item = UpdateNotice.menuItem(for: checker.status)
        expect(item?.title == "Download Rustkey 9.9.9", "menu title: \(String(describing: item?.title))")
        expect(item?.url == URL(string: "https://github.com/bigin-guild/rustkey/releases/tag/v9.9.9"), "menu URL: \(String(describing: item?.url))")

        // The offer survives a relaunch and a failed automatic check.
        let relaunched = harness.launch()
        expect(UpdateNotice.menuItem(for: relaunched.status) == item, "the offer was lost at relaunch: \(relaunched.status)")
        relaunched.setChecksDaily(true)
        harness.now = start.addingTimeInterval(day)
        relaunched.checkIfDue()
        harness.answer(500, "")
        expect(UpdateNotice.menuItem(for: relaunched.status) == item, "a failed automatic check dropped the offer: \(relaunched.status)")

        // A newer install, or a check that finds nothing newer, ends the offer.
        let upgraded = UpdateChecker(installed: "9.9.9", defaults: harness.defaults) { _, _ in }
        expect(UpdateNotice.menuItem(for: upgraded.status) == nil, "an offer of the installed version")
        harness.now = start.addingTimeInterval(2 * day)
        relaunched.check()
        harness.answer(200, #"{"tag_name": "v0.1.0"}"#)
        expect(UpdateNotice.menuItem(for: relaunched.status) == nil, "a menu item while up to date")
        expect(UpdateNotice.menuItem(for: harness.launch().status) == nil, "an offer restored after an up-to-date check")
    }
}
