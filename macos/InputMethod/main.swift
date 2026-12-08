import AppKit
import InputMethodKit

vietkey_init(0)
InputMethodState.shared.start()
// Held for the process's life: the server is what clients connect to.
let server = Bundle.main.bundleIdentifier.flatMap { bundleID in
    (Bundle.main.infoDictionary?["InputMethodConnectionName"] as? String).flatMap {
        IMKServer(name: $0, bundleIdentifier: bundleID)
    }
}
guard server != nil else {
    exit(1)
}
NSApplication.shared.run()
