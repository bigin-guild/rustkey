import AppKit
import Foundation

/// Which path transforms a key: Rustkey's event tap, or its input method.
enum InputRoute: Equatable {
    case tap
    case inputMethod

    static let inputMethodBundleID = "dev.rustkey.inputmethod.Rustkey"
    /// The versions compared: the release version, which `make release` checks is new; the build number may repeat.
    static let versionKey = "CFBundleShortVersionString"

    /// Apps where the input method types better than the tap: Chromium browsers replace a
    /// range atomically through `insertText`. Electron apps don't (their terminals ignore the
    /// range), so they stay on the tap. An app joins only after a check by hand.
    private static let browsers: Set<String> = ["com.google.chrome", "com.coccoc.coccoc", "com.microsoft.edgemac"]

    static func isBrowser(_ bundleID: String?) -> Bool {
        guard let id = bundleID?.lowercased() else {
            return false
        }
        return browsers.contains(id)
    }

    /// Apps the input method types in: the browsers, and apps built on the system WebKit (Tauri),
    /// which handle a text event posted right after a Backspace before the Backspace itself.
    static func typesThroughInputMethod(_ bundleID: String?, executable: (String) -> URL? = runningExecutable) -> Bool {
        isBrowser(bundleID) || isWebKitApp(bundleID, executable: executable)
    }

    /// The input method types only while its source is selected; with any other source
    /// Rustkey's tap types everywhere, as it always has.
    static func decide(
        rustkeySelected: Bool,
        vietnamese: Bool,
        secure: Bool,
        bundleID: String?,
        executable: (String) -> URL? = runningExecutable
    ) -> InputRoute {
        rustkeySelected && vietnamese && !secure && typesThroughInputMethod(bundleID, executable: executable)
            ? .inputMethod : .tap
    }

    private static let webKitLock = NSLock()
    private static var webKitApps: [String: Bool] = [:]

    /// A third-party app whose executable loads the system WebKit. Apple's own apps type in
    /// AppKit views or have paths of their own (Safari's address bar), so they never count.
    /// Each app's executable is read once: the answer is on every key's path.
    static func isWebKitApp(_ bundleID: String?, executable: (String) -> URL? = runningExecutable) -> Bool {
        guard let id = bundleID, !id.isEmpty, !id.lowercased().hasPrefix("com.apple.") else {
            return false
        }
        webKitLock.lock()
        defer { webKitLock.unlock() }
        if let known = webKitApps[id] {
            return known
        }
        // An app not found yet, or an executable not readable yet, is asked again: a cached "no"
        // would leave the tap and the input method, each with its own cache, routing it differently.
        guard let url = executable(id), let found = readsWebKit(url) else {
            return false
        }
        webKitApps[id] = found
        return found
    }

    private static var webKitPaths: [String: Bool] = [:]

    /// Whether the app with the keys loads the system WebKit. An app run without a bundle (a Tauri
    /// dev binary in target/debug) reports no bundle ID, so its process's executable is read instead.
    static func isWebKitTarget(
        bundleID: String?,
        pid: pid_t,
        executable: (String) -> URL? = runningExecutable,
        processExecutable: (pid_t) -> URL? = processExecutable
    ) -> Bool {
        if let id = bundleID, !id.isEmpty {
            return isWebKitApp(id, executable: executable)
        }
        guard pid > 0, let url = processExecutable(pid) else {
            return false
        }
        webKitLock.lock()
        defer { webKitLock.unlock() }
        if let known = webKitPaths[url.path] {
            return known
        }
        guard let found = readsWebKit(url) else {
            return false
        }
        webKitPaths[url.path] = found
        return found
    }

    static func processExecutable(_ pid: pid_t) -> URL? {
        NSRunningApplication(processIdentifier: pid)?.executableURL
    }

    static func runningExecutable(_ bundleID: String) -> URL? {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first?.executableURL
    }

    private static let webKitPrefix = Array("/System/Library/Frameworks/WebKit.framework/".utf8)

    /// True when a slice of the Mach-O file has a load command for the system WebKit.
    static func linksWebKit(_ url: URL) -> Bool {
        readsWebKit(url) ?? false
    }

    /// Nil when the file can't be opened, so the answer isn't kept.
    private static func readsWebKit(_ url: URL) -> Bool? {
        guard let file = try? FileHandle(forReadingFrom: url) else {
            return nil
        }
        defer { try? file.close() }
        func read(_ offset: UInt64, _ count: Int) -> [UInt8]? {
            guard (try? file.seek(toOffset: offset)) != nil,
                  let data = try? file.read(upToCount: count), data.count == count else {
                return nil
            }
            return [UInt8](data)
        }
        func word(_ bytes: [UInt8], _ at: Int, bigEndian: Bool) -> UInt32 {
            let b = bytes[at..<at + 4].map(UInt32.init)
            return bigEndian ? b[0] << 24 | b[1] << 16 | b[2] << 8 | b[3] : b[3] << 24 | b[2] << 16 | b[1] << 8 | b[0]
        }
        func slice(at offset: UInt64) -> Bool {
            guard let header = read(offset, 32), word(header, 0, bigEndian: false) == 0xFEED_FACF else {
                return false
            }
            let count = Int(word(header, 16, bigEndian: false))
            let size = Int(word(header, 20, bigEndian: false))
            guard size <= 1 << 20, let commands = read(offset + 32, size) else {
                return false
            }
            var at = 0
            for _ in 0..<count {
                guard at + 12 <= commands.count else {
                    return false
                }
                let command = word(commands, at, bigEndian: false)
                let length = Int(word(commands, at + 4, bigEndian: false))
                guard length >= 12, at + length <= commands.count else {
                    return false
                }
                // LC_LOAD_DYLIB, LC_LOAD_WEAK_DYLIB, LC_REEXPORT_DYLIB, LC_LAZY_LOAD_DYLIB, LC_LOAD_UPWARD_DYLIB
                if [0xC, 0x8000_0018, 0x8000_001F, 0x20, 0x8000_0023].contains(command) {
                    let name = at + Int(word(commands, at + 8, bigEndian: false))
                    if name < at + length, commands[name..<at + length].starts(with: webKitPrefix) {
                        return true
                    }
                }
                at += length
            }
            return false
        }
        guard let magic = read(0, 8) else {
            return false
        }
        // A universal file lists its slices big-endian; 64-bit tables (0xCAFEBABF) hold wider fields.
        switch word(magic, 0, bigEndian: true) {
        case 0xCAFE_BABE, 0xCAFE_BABF:
            let wide = word(magic, 0, bigEndian: true) == 0xCAFE_BABF
            let entry = wide ? 32 : 20
            let slices = min(Int(word(magic, 4, bigEndian: true)), 16)
            guard let table = read(8, slices * entry) else {
                return false
            }
            return (0..<slices).contains { index in
                let at = index * entry + 8
                let offset = wide
                    ? UInt64(word(table, at, bigEndian: true)) << 32 | UInt64(word(table, at + 4, bigEndian: true))
                    : UInt64(word(table, at, bigEndian: true))
                return slice(at: offset)
            }
        default:
            return slice(at: 0)
        }
    }

    /// Rustkey 0.4.7 and older don't leave browser keys to the input method, so beside them
    /// it types nothing; with no Rustkey running it types alone.
    static func rustkeyCompatible(ownVersion: String?, runningVersions: [String]) -> Bool {
        guard let ownVersion else {
            return true
        }
        return runningVersions.allSatisfy {
            !$0.isEmpty && $0.compare(ownVersion, options: .numeric) != .orderedAscending
        }
    }
}
