import Foundation

final class FakeTap {
    var trusted = true
    var present = true
    var enabled = true
    var reEnableCalls = 0
    var tearDownCalls = 0
    var rebuildCalls = 0
    var resetCalls = 0

    func makeWatchdog() -> TapWatchdog {
        TapWatchdog(
            isTrusted: { self.trusted },
            hasTap: { self.present },
            isEnabled: { self.enabled },
            reEnable: {
                self.reEnableCalls += 1
                self.enabled = true
            },
            tearDown: {
                self.tearDownCalls += 1
                self.present = false
            },
            rebuild: {
                self.rebuildCalls += 1
                self.present = true
                self.enabled = true
            },
            resetBuffer: { self.resetCalls += 1 }
        )
    }
}

@main
struct TapWatchdogTests {
    static func main() {
        var failures = 0
        failures += healthyTickFailures()
        failures += disabledTickFailures()
        failures += untrustedTickFailures()
        failures += trustRestoredFailures()
        failures += startFailures()
        failures += sessionResignFailures()
        failures += sessionReturnFailures()
        failures += tickRefreshFailures()
        failures += timerRefreshFailures()
        if failures > 0 {
            exit(1)
        }
        print("tap watchdog tests: all cases pass")
    }

    // AC-001: the menu bar mark refreshes on every tick, whatever state the tap is in.
    static func tickRefreshFailures() -> Int {
        var failures = 0
        let fake = FakeTap()
        let watchdog = fake.makeWatchdog()
        var refreshes = 0
        watchdog.onTick = { refreshes += 1 }
        watchdog.tick()
        failures += expect(refreshes == 1, "a healthy tick didn't refresh the mark: \(refreshes)")
        fake.trusted = false
        watchdog.tick()
        failures += expect(refreshes == 2, "a tick without the permission didn't refresh the mark: \(refreshes)")
        failures += expect(fake.tearDownCalls == 1, "a tick without the permission kept the tap")
        watchdog.sessionResigned()
        watchdog.tick()
        failures += expect(refreshes == 3, "a tick while the session is inactive didn't refresh the mark: \(refreshes)")
        return failures
    }

    // AC-002: the started watchdog's own timer drives the refresh; nothing else needs a timer.
    static func timerRefreshFailures() -> Int {
        let watchdog = FakeTap().makeWatchdog()
        var refreshes = 0
        watchdog.onTick = { refreshes += 1 }
        watchdog.start()
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))
        watchdog.stop()
        return expect(refreshes >= 1, "the started watchdog didn't refresh the mark within 1.5 s: \(refreshes)")
    }

    static func expect(_ condition: Bool, _ message: String) -> Int {
        guard !condition else {
            return 0
        }
        print("FAIL \(message)")
        return 1
    }

    static func healthyTickFailures() -> Int {
        let fake = FakeTap()
        let watchdog = fake.makeWatchdog()
        watchdog.tick()
        var failures = 0
        failures += expect(fake.reEnableCalls == 0, "healthy tap was re-enabled")
        failures += expect(fake.tearDownCalls == 0, "healthy tap was torn down")
        failures += expect(fake.rebuildCalls == 0, "healthy tap was rebuilt")
        failures += expect(fake.resetCalls == 0, "healthy tick dropped the word")
        return failures
    }

    static func disabledTickFailures() -> Int {
        let fake = FakeTap()
        fake.enabled = false
        let watchdog = fake.makeWatchdog()
        watchdog.tick()
        var failures = 0
        failures += expect(fake.reEnableCalls == 1, "disabled tap was not re-enabled once")
        failures += expect(fake.resetCalls == 1, "re-enabling kept the pending word")
        failures += expect(fake.tearDownCalls == 0, "disabled tap was torn down")
        failures += expect(fake.rebuildCalls == 0, "disabled tap was rebuilt")
        watchdog.tick()
        failures += expect(fake.reEnableCalls == 1, "an enabled tap was re-enabled again")
        return failures
    }

    static func untrustedTickFailures() -> Int {
        let fake = FakeTap()
        fake.trusted = false
        let watchdog = fake.makeWatchdog()
        watchdog.tick()
        watchdog.tick()
        var failures = 0
        failures += expect(fake.tearDownCalls == 1, "untrusted tap was not torn down exactly once")
        failures += expect(fake.resetCalls == 1, "tear-down kept the pending word")
        failures += expect(fake.reEnableCalls == 0, "untrusted tap was re-enabled")
        failures += expect(fake.rebuildCalls == 0, "untrusted tap was rebuilt")
        failures += expect(!fake.present, "untrusted tap is still present")
        return failures
    }

    static func trustRestoredFailures() -> Int {
        let fake = FakeTap()
        fake.trusted = false
        let watchdog = fake.makeWatchdog()
        watchdog.tick()
        fake.trusted = true
        watchdog.tick()
        var failures = 0
        failures += expect(fake.rebuildCalls == 1, "restored trust did not rebuild the tap once")
        failures += expect(fake.resetCalls == 2, "rebuilding kept the pending word")
        failures += expect(fake.tearDownCalls == 1, "torn-down tap was torn down again")
        failures += expect(fake.reEnableCalls == 0, "restored trust re-enabled instead of rebuilding")
        failures += expect(fake.present, "restored trust left no tap")
        watchdog.tick()
        failures += expect(fake.rebuildCalls == 1, "a present tap was rebuilt again")
        return failures
    }

    static func sessionResignFailures() -> Int {
        let fake = FakeTap()
        let watchdog = fake.makeWatchdog()
        watchdog.sessionResigned()
        var failures = 0
        failures += expect(fake.tearDownCalls == 1, "session resign did not tear the tap down")
        failures += expect(fake.resetCalls == 1, "session resign kept the pending word")
        failures += expect(fake.rebuildCalls == 0, "session resign rebuilt the tap")
        watchdog.tick()
        failures += expect(fake.tearDownCalls == 1, "a tick after resign touched the tap")
        failures += expect(fake.rebuildCalls == 0, "a tick after resign rebuilt the tap")
        return failures
    }

    static func startFailures() -> Int {
        var failures = 0
        var installs = 0
        let waiting = TapWatchdog.startOutcome(trusted: false) {
            installs += 1
            return true
        }
        failures += expect(waiting == .waitingForPermission, "an untrusted start did not wait: \(waiting)")
        failures += expect(installs == 0, "an untrusted start installed a tap")

        let running = TapWatchdog.startOutcome(trusted: true) { true }
        failures += expect(running == .running, "a trusted start did not run: \(running)")
        let refused = TapWatchdog.startOutcome(trusted: true) { false }
        failures += expect(refused == .failed, "a refused tap did not fail: \(refused)")

        let fake = FakeTap()
        fake.trusted = false
        fake.present = false
        let watchdog = fake.makeWatchdog()
        watchdog.tick()
        failures += expect(fake.rebuildCalls == 0, "a tick without the permission installed a tap")
        fake.trusted = true
        watchdog.tick()
        failures += expect(fake.rebuildCalls == 1, "granting the permission did not install the tap once")
        watchdog.tick()
        failures += expect(fake.rebuildCalls == 1, "a later tick installed the tap again")
        return failures
    }

    static func sessionReturnFailures() -> Int {
        let fake = FakeTap()
        let watchdog = fake.makeWatchdog()
        watchdog.sessionResigned()
        watchdog.sessionBecameActive()
        var failures = 0
        failures += expect(fake.rebuildCalls == 1, "session return did not rebuild the tap once")
        failures += expect(fake.resetCalls == 2, "session return kept the pending word")
        failures += expect(fake.tearDownCalls == 1, "session return tore the tap down")
        failures += expect(fake.present, "session return left no tap")
        watchdog.tick()
        failures += expect(fake.rebuildCalls == 1, "a tick after session return rebuilt again")
        return failures
    }
}
