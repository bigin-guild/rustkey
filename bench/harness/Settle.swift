import Foundation

/// One key's latency: from the post to the last text change of its burst.
struct SettleResult: CustomStringConvertible {
    let latency: Double?
    let timedOut: Bool
    var description: String { "latency \(latency.map { String($0) } ?? "nil"), timedOut \(timedOut)" }
}

struct LatencyStats: CustomStringConvertible {
    let p50: Double, p90: Double, p99: Double, max: Double
    let count: Int, timeouts: Int
    var description: String { "p50 \(p50) p90 \(p90) p99 \(p99) max \(max) n \(count) timeouts \(timeouts)" }
}

/// Settles a key: changes chain while each comes within `quiet` of the last.
/// An event-tap IME replaces a word by backspaces then retyping, so the first
/// change is half done; the latency is the chain's last change, never the end
/// of the quiet wait. No change within `timeout` of the post is a timeout.
func settle(postedAt: Double, changes: [Double], quiet: Double = 0.030, timeout: Double = 0.300) -> SettleResult {
    let after = changes.filter { $0 >= postedAt }.sorted()
    guard let first = after.first, first - postedAt <= timeout else {
        return SettleResult(latency: nil, timedOut: true)
    }
    var last = first
    for change in after.dropFirst() {
        guard change - last <= quiet else { break }
        last = change
    }
    return SettleResult(latency: last - postedAt, timedOut: false)
}

/// Nearest-rank percentiles over the keys that settled; timeouts are counted
/// apart so a dropped key can never lower or hide in the percentiles.
func latencyStats(_ results: [SettleResult]) -> LatencyStats? {
    let values = results.compactMap(\.latency).sorted()
    guard !values.isEmpty else { return nil }
    func rank(_ percentile: Double) -> Double {
        let r = Int((percentile / 100 * Double(values.count)).rounded(.up))
        return values[min(max(r, 1), values.count) - 1]
    }
    return LatencyStats(
        p50: rank(50), p90: rank(90), p99: rank(99), max: values[values.count - 1],
        count: values.count, timeouts: results.filter(\.timedOut).count
    )
}
