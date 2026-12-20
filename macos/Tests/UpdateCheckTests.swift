import AppKit
import Combine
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
        expect(HomebrewUpdate.command == "brew update && brew upgrade --cask rustkey",
               "Homebrew command: \(HomebrewUpdate.command)")

        // The Terminal script runs the same command, then reopens Rustkey, which the cask quits.
        let script = HomebrewUpdate.script
        expect(script.hasPrefix("#!/bin/sh\n"), "script shebang: \(script)")
        expect(script.contains("PATH=\"/opt/homebrew/bin:/usr/local/bin:$PATH\""), "script PATH: \(script)")
        // AC-001: Homebrew 7 asks before it upgrades; the script answers for the user.
        expect(script.contains("\nexport HOMEBREW_NO_ASK=1\n"), "script doesn't skip brew's prompt: \(script)")
        // A failed upgrade exits there, so its error stays in the window, under a line saying so.
        expect(script.contains("\nif ! { brew update && brew upgrade --cask rustkey; }; then\n"), "script command: \(script)")
        // AC-001: run with `brew update` passing and the upgrade failing, the script says Rustkey wasn't
        // updated, stops with an error status, and neither reopens Rustkey nor reaches the window's close.
        let failing = script
            .replacingOccurrences(of: HomebrewUpdate.command, with: "true && false")
            .replacingOccurrences(of: "open -b dev.rustkey.app", with: "echo REOPENED")
            .replacingOccurrences(of: "nohup osascript", with: "echo CLOSED; nohup true")
        expect(failing != script && !failing.contains("brew upgrade"), "script stand-in for brew: \(failing)")
        let shell = Process()
        shell.executableURL = URL(fileURLWithPath: "/bin/sh")
        shell.arguments = ["-c", failing]
        let output = Pipe()
        shell.standardOutput = output
        shell.standardError = output
        do {
            try shell.run()
            let said = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            shell.waitUntilExit()
            expect(said.hasSuffix("\n\(HomebrewUpdate.notUpdated)\n"), "failed brew, script output: \(said)")
            expect(!said.contains("REOPENED") && !said.contains("CLOSED"), "failed brew reopens or closes: \(said)")
            expect(shell.terminationStatus != 0, "failed brew, script status: \(shell.terminationStatus)")
        } catch {
            expect(false, "failed brew, script run: \(error)")
        }
        expect(HomebrewUpdate.notUpdated == "Rustkey wasn’t updated. The error from Homebrew is above.",
               "failure line: \(HomebrewUpdate.notUpdated)")
        expect(!HomebrewUpdate.notUpdated.contains("'"), "the failure line breaks its shell quotes")
        expect(script.contains("\nopen -b dev.rustkey.app || exit\n"), "script reopen: \(script)")
        // AC-003: after a successful one the script closes its own window, found by its tty.
        let reopen = script.range(of: "open -b dev.rustkey.app || exit\n")
        let close = script.range(of: "nohup osascript -e")
        expect(reopen != nil && close != nil && reopen!.upperBound <= close!.lowerBound,
               "the window doesn't close after brew finishes: \(script)")
        expect(script.contains("if tty of t is item 1 of argv then"), "script closes a window other than its own: \(script)")
        // Opened as a tab, closing the window would close the user's other tabs too.
        expect(script.contains("\nif (count of tabs of w) is 1 then close w\n"), "script closes a window with other tabs: \(script)")
        expect(!script.contains("\nclose w\n"), "script closes the window without counting its tabs: \(script)")
        // Terminal still lists closed windows, whose tabs can't be read; one mustn't stop the search.
        expect(script.contains("\ntry\nrepeat with t in tabs of w\n"), "a closed window stops the search: \(script)")
        // Terminal asks before closing a window whose processes still run, so the close waits for the shell to exit.
        expect(script.contains("on run argv\ndelay 1\n"), "the close doesn't wait for the shell: \(script)")
        expect(script.hasSuffix("\"$(tty)\" >/dev/null 2>&1 </dev/null &\n"), "script close step: \(script)")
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

        // AC-001: a copy that can update itself offers Update Now, in Settings and in the menu.
        var installs: [String] = []
        var installing: (() -> Void)?
        var finishInstall: ((Bool) -> Void)?
        let install: UpdateChecker.Install = { version, started, done in
            installs.append(version)
            installing = started
            finishInstall = done
        }
        var brewRuns = 0
        let updater = UpdateChecker(installed: "0.1.0", route: .install, install: install,
                                    homebrew: { _ in brewRuns += 1 }, fetch: fetch)
        expect(!updater.canUpdate, "Update Now before any check")
        updater.check()
        answer(reply(200, #"{"tag_name": "v0.2.0"}"#))
        expect(updater.canUpdate, "no Update Now for a newer version: \(updater.status)")
        expect(updater.showsUpdateNow, "a DMG copy shows no Update Now: \(updater.status)")
        expect(updater.downloadLink == nil, "a Download link beside Update Now")
        let offer = UpdateNotice.menuItem(for: updater.status, installs: updater.canUpdate)
        expect(offer?.title == "Update to Rustkey 0.2.0", "menu title: \(String(describing: offer?.title))")
        expect(offer?.installs == true, "the menu item only opens the release page")
        expect(UpdateNotice.menuItem(for: updater.status) == UpdateNotice(title: "Download Rustkey 0.2.0",
               url: URL(string: "https://github.com/bigin-guild/rustkey/releases/tag/v0.2.0")!),
               "the download item changed: \(String(describing: UpdateNotice.menuItem(for: updater.status)))")
        do {
            let general = SettingsWindowController(state: state, updates: updater)
            general.select(.general)
            general.window?.contentView?.layoutSubtreeIfNeeded()
            expect(general.window != nil, "Settings did not build with Update Now")
        }

        // AC-003: while it runs the buttons are off, and a second click or the menu starts nothing.
        let sentBefore = requests.count
        updater.update()
        expect(installs == ["0.2.0"], "installs after one click: \(installs)")
        expect(brewRuns == 0, "a DMG copy opened the brew script")
        expect(updater.status == .downloading("0.2.0"), "status while downloading: \(updater.status)")
        expect(updater.status.message == "Downloading Rustkey 0.2.0…", "downloading message: \(updater.status.message)")
        expect(!updater.canUpdate && !updater.canCheck, "a button is enabled while downloading")
        expect(updater.showsUpdateNow, "Update Now disappeared while downloading, taking the focus with it")
        updater.update()
        updater.check()
        expect(installs.count == 1 && requests.count == sentBefore, "a second click started something: \(installs), \(requests.count - sentBefore) checks")
        expect(UpdateNotice.menuItem(for: updater.status, installs: updater.canUpdate) == nil, "a menu item while updating")
        installing?()
        expect(updater.status == .installing("0.2.0"), "status while installing: \(updater.status)")
        expect(updater.status.message == "Installing Rustkey 0.2.0…", "installing message: \(updater.status.message)")
        expect(!updater.canUpdate && !updater.canCheck, "a button is enabled while installing")
        expect(updater.showsUpdateNow, "Update Now disappeared while installing")

        // AC-006: a failure says so, offers the download instead, and the check works again.
        finishInstall?(false)
        expect(updater.status == .installFailed("0.2.0"), "status after a failed install: \(updater.status)")
        expect(updater.status.message == "Couldn't install the update. Download it instead.",
               "failed install message: \(updater.status.message)")
        expect(updater.status.download?.absoluteString == "https://github.com/bigin-guild/rustkey/releases/tag/v0.2.0",
               "no download link after a failed install: \(String(describing: updater.status.download))")
        expect(updater.canCheck, "Check for Updates stays disabled after a failed install")
        expect(!updater.canUpdate, "Update Now offered again right after it failed")
        expect(!updater.showsUpdateNow, "Update Now still shows after it failed")
        expect(updater.downloadLink?.absoluteString == "https://github.com/bigin-guild/rustkey/releases/tag/v0.2.0",
               "no Download link after a failed install: \(String(describing: updater.downloadLink))")
        expect(UpdateNotice.menuItem(for: updater.status, installs: updater.canUpdate)?.title == "Download Rustkey 0.2.0",
               "menu after a failed install: \(String(describing: UpdateNotice.menuItem(for: updater.status, installs: updater.canUpdate)))")
        expect(updater.status.announcement == updater.status.message, "the failure isn't announced")

        // Installed, but the relaunch didn't happen: the user can restart to finish.
        do {
            var finish: ((Bool) -> Void)?
            let installedOne = UpdateChecker(installed: "0.1.0", route: .install, install: { _, _, done in finish = done }, fetch: fetch)
            installedOne.check()
            answer(reply(200, #"{"tag_name": "v0.2.0"}"#))
            installedOne.update()
            finish?(true)
            expect(installedOne.status == .installed("0.2.0"), "status after the install: \(installedOne.status)")
            expect(installedOne.status.message == "Rustkey 0.2.0 is installed. Restart Rustkey to finish.",
                   "installed message: \(installedOne.status.message)")
            expect(installedOne.needsRestart, "no Restart Now after the install")
            expect(!installedOne.canCheck && !installedOne.showsUpdateNow, "a check or Update Now after the install")
            expect(UpdateNotice.menuItem(for: installedOne.status, installs: installedOne.canUpdate) == nil,
                   "a menu offer after the install")
        }
        expect(!updater.needsRestart, "Restart Now after a failed install")

        // AC-001: a Homebrew copy gets the same Update Now; it runs brew in Terminal, never the in-place install.
        do {
            var runs = 0
            var finishRun: ((Bool) -> Void)?
            let installsBefore = installs.count
            let brew = UpdateChecker(installed: "0.1.0", route: .homebrew, install: install,
                                     homebrew: { done in runs += 1; finishRun = done }, fetch: fetch)
            expect(!brew.canUpdate && !brew.showsUpdateNow, "Homebrew: Update Now before any check")
            brew.check()
            answer(reply(200, #"{"tag_name": "v0.2.0"}"#))
            expect(brew.canUpdate && brew.showsUpdateNow, "Homebrew: no Update Now for a newer version: \(brew.status)")
            expect(brew.downloadLink == nil, "Homebrew: a Download link beside Update Now")
            let item = UpdateNotice.menuItem(for: brew.status, installs: brew.canUpdate)
            expect(item?.title == "Update to Rustkey 0.2.0" && item?.installs == true,
                   "Homebrew menu item: \(String(describing: item))")
            do {
                let general = SettingsWindowController(state: state, updates: brew)
                general.select(.general)
                general.window?.contentView?.layoutSubtreeIfNeeded()
                expect(general.window != nil, "Settings did not build for a Homebrew copy")
            }
            var published = 0
            let watch = brew.$status.dropFirst().sink { _ in published += 1 }
            brew.update()
            // A second click while Terminal is still opening would start brew twice.
            expect(!brew.canUpdate && brew.showsUpdateNow, "Homebrew: Update Now enabled or gone while Terminal opens")
            brew.update()
            expect(runs == 1, "Homebrew: brew script runs after one click and a double click: \(runs)")
            expect(installs.count == installsBefore, "Homebrew: the in-place install ran")
            finishRun?(true)
            expect(brew.status == .available("0.2.0"), "Homebrew: status after Terminal opened: \(brew.status)")
            // Re-publishing the offer would have VoiceOver read "is available" as if the click did nothing.
            expect(published == 0, "Homebrew: status published \(published) time(s) after Terminal opened")
            watch.cancel()
            expect(brew.canUpdate, "Homebrew: Update Now disabled after Terminal opened")

            // AC-002: Terminal can't open the script: say so with the command, and let the user try again.
            brew.update()
            finishRun?(false)
            expect(brew.status == .terminalFailed("0.2.0"), "Homebrew: status after Terminal failed: \(brew.status)")
            expect(brew.status.message == "Couldn't open Terminal. Run “brew update && brew upgrade --cask rustkey” in Terminal yourself.",
                   "Terminal failure message: \(brew.status.message)")
            expect(brew.status.announcement == brew.status.message, "the Terminal failure isn't announced")
            expect(brew.canUpdate && brew.showsUpdateNow, "Homebrew: no retry after Terminal failed")
            expect(brew.downloadLink == nil, "Homebrew: a Download link after Terminal failed")
            expect(UpdateNotice.menuItem(for: brew.status, installs: brew.canUpdate)?.title == "Update to Rustkey 0.2.0",
                   "Homebrew menu after Terminal failed")
            brew.update()
            expect(runs == 3, "Homebrew: a second try didn't run the script: \(runs)")
            finishRun?(true)
            expect(brew.status == .available("0.2.0"), "Homebrew: status after a retry: \(brew.status)")
            expect(installs.count == installsBefore, "Homebrew: the in-place install ran")
        }

        // AC-004: a copy that can't update itself keeps the Download link and runs nothing.
        do {
            var runs = 0
            let installsBefore = installs.count
            let other = UpdateChecker(installed: "0.1.0", route: .download, install: install,
                                      homebrew: { _ in runs += 1 }, fetch: fetch)
            other.check()
            answer(reply(200, #"{"tag_name": "v0.2.0"}"#))
            expect(!other.canUpdate && !other.showsUpdateNow, "a download-only copy offers Update Now")
            expect(other.downloadLink?.absoluteString == "https://github.com/bigin-guild/rustkey/releases/tag/v0.2.0",
                   "download-only link: \(String(describing: other.downloadLink))")
            other.update()
            expect(installs.count == installsBefore && runs == 0, "a download-only copy installed or ran brew")
            expect(UpdateNotice.menuItem(for: other.status, installs: other.canUpdate)?.title == "Download Rustkey 0.2.0",
                   "download-only menu title")
        }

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
