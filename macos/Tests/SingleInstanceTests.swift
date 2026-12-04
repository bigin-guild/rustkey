import Foundation

@main
struct SingleInstanceTests {
    static func main() {
        if !findsAnotherCopyOnly() {
            exit(1)
        }
        print("single instance tests: all cases pass")
    }

    static func findsAnotherCopyOnly() -> Bool {
        var ok = true
        func expect(_ actual: pid_t?, _ expected: pid_t?, _ message: String) {
            if actual != expected {
                print("FAIL \(message): \(String(describing: actual))")
                ok = false
            }
        }
        let id = "dev.rustkey.app"
        expect(SingleInstance.other(bundleID: id, ownPID: 10, running: [(id, 10)]), nil, "only this copy")
        expect(SingleInstance.other(bundleID: id, ownPID: 10, running: [(id, 10), (id, 42)]), 42, "a second copy")
        expect(
            SingleInstance.other(bundleID: id, ownPID: 10, running: [("com.apple.TextEdit", 7), (nil, 8), (id, 10)]),
            nil,
            "other apps"
        )
        expect(SingleInstance.other(bundleID: nil, ownPID: 10, running: [(nil, 11)]), nil, "no bundle ID of our own")
        return ok
    }
}
