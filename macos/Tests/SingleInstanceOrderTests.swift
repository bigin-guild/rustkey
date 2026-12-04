import Foundation

@main
struct SingleInstanceOrderTests {
    static func main() {
        var ok = true
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                ok = false
            }
        }
        let now = Date()
        let earlier = now.addingTimeInterval(-5)
        let me = SingleInstance.Copy(pid: 20, launched: now, terminated: false)

        expect(SingleInstance.yields(me, to: .init(pid: 10, launched: earlier, terminated: false)), "a newer copy stays beside an older one")
        expect(!SingleInstance.yields(me, to: .init(pid: 30, launched: now.addingTimeInterval(5), terminated: false)), "an older copy quits for a newer one")
        expect(!SingleInstance.yields(me, to: .init(pid: 10, launched: earlier, terminated: true)), "a copy quits for one that is already quitting")
        expect(SingleInstance.yields(me, to: .init(pid: 10, launched: now, terminated: false)), "a tie does not go to the higher PID")
        expect(!SingleInstance.yields(me, to: .init(pid: 30, launched: now, terminated: false)), "a tie goes to the lower PID")
        expect(!SingleInstance.yields(me, to: .init(pid: 30, launched: nil, terminated: false)), "without a launch date the lower PID stays")
        expect(SingleInstance.yields(me, to: .init(pid: 10, launched: nil, terminated: false)), "without a launch date the higher PID quits")

        // Two copies started together: exactly one quits.
        let a = SingleInstance.Copy(pid: 41, launched: now, terminated: false)
        let b = SingleInstance.Copy(pid: 42, launched: now, terminated: false)
        expect(SingleInstance.yields(a, to: b) != SingleInstance.yields(b, to: a), "two copies started together both quit or both stay")

        if !ok {
            exit(1)
        }
        print("single instance order tests: all cases pass")
    }
}
