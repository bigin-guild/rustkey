import AppKit
import SwiftUI

@main
struct UpdateCheckTests {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        vietkey_init(0)
        var failures = 0
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }
        func reply(_ status: Int, _ body: String) -> (Data?, URLResponse?, Error?) {
            let url = URL(string: "https://api.github.com/repos/bigin-guild/rustkey/releases/latest")!
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            return (Data(body.utf8), response, nil)
        }

        // A fetch that records each request and answers when told to.
        var requests: [URLRequest] = []
        var pending: [((Data?, URLResponse?, Error?)) -> Void] = []
        let fetch: UpdateChecker.Fetch = { request, done in
            requests.append(request)
            pending.append { done($0.0, $0.1, $0.2) }
        }
        func answer(_ result: (Data?, URLResponse?, Error?)) {
            let first = pending.removeFirst()
            first(result)
        }

        // AC-001: building Settings and showing General makes no request.
        let name = "dev.rustkey.update-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let state = AppState(defaults: defaults)
        let checker = UpdateChecker(installed: "0.1.0", fetch: fetch)
        let controller = SettingsWindowController(state: state, updates: checker)
        controller.select(.general)
        controller.window?.contentView?.layoutSubtreeIfNeeded()
        expect(requests.isEmpty, "opening General made \(requests.count) request(s)")
        expect(checker.status == .idle, "a new checker is not idle: \(checker.status)")

        // AC-002, AC-005: one click, one plain GET; a second click while checking does nothing.
        checker.check()
        checker.check()
        expect(requests.count == 1, "two clicks while checking made \(requests.count) requests")
        expect(checker.status == .checking, "status while checking: \(checker.status)")
        expect(checker.status.message == "Checking…", "checking message: \(checker.status.message)")
        expect(!checker.canCheck, "the button is enabled while checking")
        if let request = requests.first {
            expect(request.url?.absoluteString == "https://api.github.com/repos/bigin-guild/rustkey/releases/latest",
                   "request URL: \(String(describing: request.url))")
            expect(request.httpMethod == "GET", "request method: \(String(describing: request.httpMethod))")
            expect(request.httpBody == nil, "the request has a body")
            let headers = request.allHTTPHeaderFields ?? [:]
            expect(Set(headers.keys) == ["User-Agent", "Accept", "Accept-Language"], "request headers: \(headers)")
            expect(headers["User-Agent"] == "Rustkey", "User-Agent: \(String(describing: headers["User-Agent"]))")
            expect(!request.httpShouldHandleCookies, "the request sends cookies")
        }

        // AC-003: a newer release is offered with its page; the same or older is up to date.
        answer(reply(200, #"{"tag_name": "v0.2.0", "html_url": "https://evil.example/"}"#))
        expect(checker.status == .available("0.2.0"), "newer release: \(checker.status)")
        expect(checker.status.message == "Rustkey 0.2.0 is available.", "available message: \(checker.status.message)")
        expect(checker.status.download?.absoluteString == "https://github.com/bigin-guild/rustkey/releases/tag/v0.2.0",
               "download link: \(String(describing: checker.status.download))")
        expect(HomebrewUpdate.prompt == "Installed with Homebrew?", "Homebrew prompt: \(HomebrewUpdate.prompt)")
        expect(HomebrewUpdate.command == "brew update && brew upgrade --cask rustkey",
               "Homebrew command: \(HomebrewUpdate.command)")

        // The Terminal script runs the same command, then reopens Rustkey, which the cask quits.
        let script = HomebrewUpdate.script
        expect(script.hasPrefix("#!/bin/sh\n"), "script shebang: \(script)")
        expect(script.contains("PATH=\"/opt/homebrew/bin:/usr/local/bin:$PATH\""), "script PATH: \(script)")
        expect(script.contains("\nbrew update && brew upgrade --cask rustkey && open -b dev.rustkey.app\n"),
               "script command: \(script)")
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("rustkey-homebrew-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        for round in ["first", "again"] {
            do {
                let file = try HomebrewUpdate.writeScript(in: folder)
                expect(file.lastPathComponent == "Rustkey Update.command", "\(round) script name: \(file.lastPathComponent)")
                expect((try? String(contentsOf: file, encoding: .utf8)) == script, "\(round) script contents")
                let mode = (try? FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int) ?? 0
                expect(mode == 0o700, "\(round) script mode: \(String(mode, radix: 8))")
            } catch {
                expect(false, "\(round) script write: \(error)")
            }
        }
        expect(checker.canCheck, "the button stays disabled after a result")

        for (tag, label) in [("v0.1.0", "same"), ("v0.0.9", "older"), ("v0.1.0", "same again")] {
            checker.check()
            answer(reply(200, "{\"tag_name\": \"\(tag)\"}"))
            expect(checker.status == .upToDate("0.1.0"), "\(label) release: \(checker.status)")
            expect(checker.status.message == "Rustkey 0.1.0 is the latest version.",
                   "\(label) message: \(checker.status.message)")
            expect(checker.status.download == nil, "\(label) release offers a download")
        }
        let tenth = UpdateChecker(installed: "0.9.0", fetch: fetch)
        tenth.check()
        answer(reply(200, #"{"tag_name": "v0.10.0"}"#))
        expect(tenth.status == .available("0.10.0"), "0.10.0 is not newer than 0.9.0: \(tenth.status)")

        // AC-004: every failure says so and lets the user try again.
        let failures_: [(String, (Data?, URLResponse?, Error?))] = [
            ("a network error", (nil, nil, URLError(.notConnectedToInternet))),
            ("HTTP 404", reply(404, #"{"message": "Not Found"}"#)),
            ("HTTP 500", reply(500, "")),
            ("not JSON", reply(200, "<html>")),
            ("no tag", reply(200, #"{"name": "Rustkey"}"#)),
            ("a bad tag", reply(200, #"{"tag_name": "v1.2"}"#)),
            ("a tag with a newline", reply(200, #"{"tag_name": "v1.2.3\nx"}"#)),
            ("a tag that isn't a string", reply(200, #"{"tag_name": 3}"#)),
        ]
        for (label, result) in failures_ {
            checker.check()
            answer(result)
            expect(checker.status == .failed, "\(label): \(checker.status)")
            expect(checker.status.message == "Couldn't check for updates. Try again later.",
                   "\(label) message: \(checker.status.message)")
            expect(checker.canCheck, "\(label) left the button disabled")
        }
        let unknown = UpdateChecker(installed: nil, fetch: fetch)
        let before = requests.count
        unknown.check()
        if requests.count > before {
            answer(reply(200, #"{"tag_name": "v0.2.0"}"#))
        }
        expect(unknown.status == .failed, "an unreadable installed version: \(unknown.status)")

        // The window grows with the result, so no line of the pane is clipped.
        do {
            let fresh = UpdateChecker(installed: "0.1.0", fetch: fetch)
            let grown = SettingsWindowController(state: state, updates: fresh)
            grown.select(.general)
            grown.window?.contentView?.layoutSubtreeIfNeeded()
            let before = grown.window?.contentLayoutRect.height ?? 0
            fresh.check()
            answer(reply(200, #"{"tag_name": "v0.2.0"}"#))
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            let after = grown.window?.contentLayoutRect.height ?? 0
            let generalIndex = SettingsTab.allCases.firstIndex(of: .general) ?? 3
            let pane = grown.window?.contentViewController
                .flatMap { $0 as? NSTabViewController }
                .flatMap { $0.tabViewItems[generalIndex].viewController?.view.fittingSize.height } ?? 0
            expect(after > before + 20, "the window did not grow for the result: \(before) → \(after)")
            expect(abs(after - pane) < 1, "window \(after) pt for a \(pane) pt pane")
        }

        // On the wire: the live session sends only fixed headers, nothing from the Mac's settings.
        if let server = LoopbackServer(body: #"{"tag_name": "v0.1.0"}"#) {
            let live = UpdateChecker.live(installed: "0.1.0", endpoint: server.url, defaults: nil)
            live.check()
            let deadline = Date().addingTimeInterval(5)
            while live.status == .checking && Date() < deadline {
                RunLoop.main.run(until: Date().addingTimeInterval(0.01))
            }
            expect(live.status == .upToDate("0.1.0"), "loopback reply: \(live.status)")
            let lines = server.request.components(separatedBy: "\r\n")
            expect(lines.first?.hasPrefix("GET ") == true, "request line: \(String(describing: lines.first))")
            var headers: [String: String] = [:]
            for line in lines.dropFirst() where line.contains(":") {
                let parts = line.split(separator: ":", maxSplits: 1)
                headers[parts[0].lowercased()] = parts[1].trimmingCharacters(in: .whitespaces)
            }
            let allowed: Set<String> = ["host", "accept", "accept-language", "accept-encoding", "connection", "user-agent"]
            expect(Set(headers.keys).isSubset(of: allowed), "headers beyond the fixed set: \(headers)")
            expect(headers["accept-language"] == "en", "Accept-Language on the wire: \(String(describing: headers["accept-language"]))")
            expect(headers["user-agent"] == "Rustkey", "User-Agent on the wire: \(String(describing: headers["user-agent"]))")
            expect(headers["cookie"] == nil, "a cookie was sent")
        } else {
            expect(false, "the loopback server did not start")
        }

        // VoiceOver hears each result.
        expect(UpdateStatus.idle.announcement == nil, "idle announces: \(String(describing: UpdateStatus.idle.announcement))")
        for status in [UpdateStatus.checking, .upToDate("0.1.0"), .available("0.2.0"), .failed] {
            expect(status.announcement == status.message, "\(status) announces \(String(describing: status.announcement))")
        }
        expect(UpdateStatus.available("0.2.0").downloadLabel == "Download Rustkey 0.2.0",
               "download label: \(String(describing: UpdateStatus.available("0.2.0").downloadLabel))")

        // A reply that arrives off the main thread still updates the status on it.
        let background = UpdateChecker(installed: "0.1.0") { _, done in
            DispatchQueue.global().async {
                let result = reply(200, #"{"tag_name": "v0.3.0"}"#)
                done(result.0, result.1, result.2)
            }
        }
        background.check()
        let deadline = Date().addingTimeInterval(2)
        while background.status == .checking && Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
        expect(background.status == .available("0.3.0"), "a background reply: \(background.status)")

        if failures > 0 {
            exit(1)
        }
        print("update check tests: all cases pass")
    }
}

/// Serves one HTTP reply on 127.0.0.1 and keeps the raw request it received.
final class LoopbackServer {
    let url: URL
    private let socket: Int32
    private let lock = NSLock()
    private var received = ""

    var request: String {
        lock.lock()
        defer { lock.unlock() }
        return received
    }

    init?(body: String) {
        let fd = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        socket = fd
        guard fd >= 0 else {
            return nil
        }
        var address = sockaddr_in()
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        address.sin_port = 0
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let bound = withUnsafeMutablePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(fd, $0, length) == 0 && listen(fd, 1) == 0 && getsockname(fd, $0, &length) == 0
            }
        }
        guard bound else {
            close(fd)
            return nil
        }
        url = URL(string: "http://127.0.0.1:\(UInt16(bigEndian: address.sin_port))/repos/bigin-guild/rustkey/releases/latest")!
        let listener = fd
        Thread.detachNewThread { [self] in
            let client = accept(listener, nil, nil)
            guard client >= 0 else {
                return
            }
            var bytes: [UInt8] = []
            var buffer = [UInt8](repeating: 0, count: 4096)
            while !String(decoding: bytes, as: UTF8.self).contains("\r\n\r\n") {
                let count = read(client, &buffer, buffer.count)
                if count <= 0 {
                    break
                }
                bytes += buffer[0..<count]
            }
            lock.lock()
            received = String(decoding: bytes, as: UTF8.self)
            lock.unlock()
            let reply = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n\(body)"
            _ = reply.withCString { write(client, $0, strlen($0)) }
            close(client)
            close(listener)
        }
    }
}
