import Foundation

@main
struct SettleTests {
    static func main() {
        var failures = 0
        failures += settleFailures()
        failures += statsFailures()
        if failures > 0 {
            exit(1)
        }
        print("settle tests: all cases pass")
    }

    static func check(_ ok: Bool, _ what: String) -> Int {
        if ok { return 0 }
        print("FAIL \(what)")
        return 1
    }

    static func near(_ a: Double?, _ b: Double) -> Bool {
        guard let a else { return false }
        return abs(a - b) < 1e-9
    }

    // AC-006: the latency is the last change of a burst, not the end of the wait.
    static func settleFailures() -> Int {
        var failures = 0

        let chain = settle(postedAt: 0, changes: [0.010, 0.020, 0.045])
        failures += check(near(chain.latency, 0.045) && !chain.timedOut, "chained changes settle at the last one: \(chain)")

        let gap = settle(postedAt: 0, changes: [0.010, 0.080])
        failures += check(near(gap.latency, 0.010) && !gap.timedOut, "a change after the quiet window is not this key's: \(gap)")

        let none = settle(postedAt: 0, changes: [])
        failures += check(none.timedOut && none.latency == nil, "no change is a timeout: \(none)")

        let late = settle(postedAt: 0, changes: [0.350])
        failures += check(late.timedOut && late.latency == nil, "a first change after 300 ms is a timeout: \(late)")

        let before = settle(postedAt: 1.0, changes: [0.995, 1.012])
        failures += check(near(before.latency, 0.012), "changes before the post are ignored: \(before)")

        let unsorted = settle(postedAt: 0, changes: [0.020, 0.010])
        failures += check(near(unsorted.latency, 0.020), "change order does not matter: \(unsorted)")

        return failures
    }

    // AC-005: nearest-rank percentiles; timeouts counted apart.
    static func statsFailures() -> Int {
        var failures = 0

        var results = (1...100).map { SettleResult(latency: Double($0) / 1000, timedOut: false) }
        results += Array(repeating: SettleResult(latency: nil, timedOut: true), count: 3)
        if let stats = latencyStats(results) {
            failures += check(near(stats.p50, 0.050), "p50 of 1…100 ms is 50 ms: \(stats)")
            failures += check(near(stats.p90, 0.090), "p90 is 90 ms: \(stats)")
            failures += check(near(stats.p99, 0.099), "p99 is 99 ms: \(stats)")
            failures += check(near(stats.max, 0.100), "max is 100 ms: \(stats)")
            failures += check(stats.count == 100, "count excludes timeouts: \(stats)")
            failures += check(stats.timeouts == 3, "timeouts counted: \(stats)")
        } else {
            failures += check(false, "stats for 100 samples")
        }

        let small = [5.0, 1.0, 3.0].map { SettleResult(latency: $0, timedOut: false) }
        if let stats = latencyStats(small) {
            failures += check(near(stats.p50, 3.0), "nearest-rank p50 of [1,3,5] is 3: \(stats)")
            failures += check(near(stats.p99, 5.0), "nearest-rank p99 of [1,3,5] is 5: \(stats)")
        } else {
            failures += check(false, "stats for 3 samples")
        }

        let allTimeouts = [SettleResult(latency: nil, timedOut: true)]
        failures += check(latencyStats(allTimeouts) == nil, "no latencies gives no percentiles")

        return failures
    }
}
