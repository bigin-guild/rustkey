import Foundation
import Security

@main
struct UpdateInstallTests {
    static func main() {
        var failures = 0
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }
        let files = FileManager.default
        let root = files.temporaryDirectory.appendingPathComponent("rustkey-install-tests-\(UUID().uuidString)")
        try? files.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: root) }

        func waitFor(_ condition: () -> Bool, seconds: TimeInterval = 10) {
            let deadline = Date().addingTimeInterval(seconds)
            while !condition() && Date() < deadline {
                RunLoop.main.run(until: Date().addingTimeInterval(0.01))
            }
        }
        @discardableResult
        func shell(_ path: String, _ arguments: [String]) -> Int32 {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: path)
            process.arguments = arguments
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            guard (try? process.run()) != nil else {
                return -1
            }
            process.waitUntilExit()
            return process.terminationStatus
        }
        /// A bundle with an Info.plist and a marker file saying which copy it is.
        func makeApp(at url: URL, version: String, marker: String, executable: Bool = false) {
            try? files.createDirectory(at: url.appendingPathComponent("Contents/MacOS"), withIntermediateDirectories: true)
            try? files.createDirectory(at: url.appendingPathComponent("Contents/Resources"), withIntermediateDirectories: true)
            let plist: [String: Any] = [
                "CFBundleIdentifier": "dev.rustkey.app",
                "CFBundleShortVersionString": version,
                "CFBundleExecutable": "Rustkey",
                "CFBundlePackageType": "APPL",
            ]
            (plist as NSDictionary).write(to: url.appendingPathComponent("Contents/Info.plist"), atomically: true)
            try? Data(marker.utf8).write(to: url.appendingPathComponent("Contents/Resources/marker"))
            if executable {
                try? files.copyItem(atPath: "/usr/bin/true", toPath: url.appendingPathComponent("Contents/MacOS/Rustkey").path)
            }
        }
        func marker(_ app: URL) -> String? {
            (try? Data(contentsOf: app.appendingPathComponent("Contents/Resources/marker"))).map { String(decoding: $0, as: UTF8.self) }
        }

        // AC-002: the download URL is built from the version, and the request carries only fixed headers.
        let url = UpdateInstall.downloadURL(version: "0.6.0")
        expect(url.absoluteString == "https://github.com/bigin-guild/rustkey/releases/download/v0.6.0/Rustkey.dmg",
               "download URL: \(url)")
        let request = UpdateInstall.request(url)
        expect(request.httpMethod == "GET", "download method: \(String(describing: request.httpMethod))")
        expect(request.httpBody == nil, "the download has a body")
        expect(!request.httpShouldHandleCookies, "the download sends cookies")
        let headers = request.allHTTPHeaderFields ?? [:]
        expect(headers == ["User-Agent": "Rustkey", "Accept": "application/octet-stream", "Accept-Language": "en"],
               "download headers: \(headers)")

        // AC-002 on the wire: the live download sends only the fixed headers and keeps the file.
        if let server = FileServer(body: Data("disk image".utf8)) {
            var result: Result<URL, Error>?
            let target = root.appendingPathComponent("wire.dmg")
            UpdateInstall.liveDownload(UpdateInstall.request(server.url), maxBytes: 1024, to: target) { result = $0 }
            waitFor { result != nil }
            if case .success(let file)? = result {
                expect((try? Data(contentsOf: file)) == Data("disk image".utf8), "downloaded bytes")
            } else {
                expect(false, "loopback download: \(String(describing: result))")
            }
            let lines = server.request.components(separatedBy: "\r\n")
            expect(lines.first == "GET /bigin-guild/rustkey/releases/download/v0.6.0/Rustkey.dmg HTTP/1.1",
                   "request line: \(String(describing: lines.first))")
            var wire: [String: String] = [:]
            for line in lines.dropFirst() where line.contains(":") {
                let parts = line.split(separator: ":", maxSplits: 1)
                wire[parts[0].lowercased()] = parts[1].trimmingCharacters(in: .whitespaces)
            }
            let allowed: Set<String> = ["host", "accept", "accept-language", "accept-encoding", "connection", "user-agent"]
            expect(Set(wire.keys).isSubset(of: allowed), "download headers beyond the fixed set: \(wire)")
            expect(wire["accept-language"] == "en", "Accept-Language on the wire: \(String(describing: wire["accept-language"]))")
            expect(wire["user-agent"] == "Rustkey", "User-Agent on the wire: \(String(describing: wire["user-agent"]))")
        } else {
            expect(false, "the loopback server did not start")
        }

        // AC-006: the live download refuses a reply over the limit and a non-200 reply.
        for (label, server) in [("too big", FileServer(body: Data(repeating: 7, count: 4096))),
                                ("404", FileServer(body: Data("no".utf8), status: "404 Not Found"))] {
            guard let server else {
                expect(false, "\(label): the loopback server did not start")
                continue
            }
            var result: Result<URL, Error>?
            let target = root.appendingPathComponent("refused-\(label).dmg")
            UpdateInstall.liveDownload(UpdateInstall.request(server.url), maxBytes: 1024, to: target) { result = $0 }
            waitFor { result != nil }
            if case .success? = result {
                expect(false, "\(label) download was accepted")
            }
            expect(result != nil, "\(label) download never finished")
            expect(!files.fileExists(atPath: target.path), "\(label) download left a file")
        }

        // AC-004: the requirement pins Apple's anchor, the running team, notarization and, for the app, its ID.
        let appRequirement = UpdateInstall.requirement(team: "ABCDE12345", app: true)
        expect(appRequirement == #"anchor apple generic and certificate leaf[subject.OU] = "ABCDE12345" and notarized and identifier "dev.rustkey.app""#,
               "app requirement: \(appRequirement)")
        let imageRequirement = UpdateInstall.requirement(team: "ABCDE12345", app: false)
        expect(imageRequirement == #"anchor apple generic and certificate leaf[subject.OU] = "ABCDE12345" and notarized"#,
               "image requirement: \(imageRequirement)")
        // The check itself: an Apple-signed app passes Apple's anchor, so a refusal below is the requirement's.
        expect(UpdateInstall.isValid(URL(fileURLWithPath: "/System/Applications/Calculator.app"), requirement: "anchor apple"),
               "Calculator fails `anchor apple`")
        let unsigned = root.appendingPathComponent("unsigned/Rustkey.app")
        makeApp(at: unsigned, version: "0.6.0", marker: "unsigned", executable: true)
        expect(!UpdateInstall.isValid(unsigned, requirement: appRequirement), "an unsigned app passed")
        expect(!UpdateInstall.isValid(unsigned, requirement: "anchor apple generic"), "an unsigned app passed a bare anchor")
        let adhoc = root.appendingPathComponent("adhoc/Rustkey.app")
        makeApp(at: adhoc, version: "0.6.0", marker: "adhoc", executable: true)
        expect(shell("/usr/bin/codesign", ["--force", "--sign", "-", adhoc.path]) == 0, "ad-hoc signing the fixture")
        expect(!UpdateInstall.isValid(adhoc, requirement: appRequirement), "an ad-hoc signed app passed")
        expect(!UpdateInstall.isValid(adhoc, requirement: "anchor apple generic"), "an ad-hoc app passed Apple's anchor")
        expect(!UpdateInstall.isValid(URL(fileURLWithPath: "/System/Applications/Calculator.app"), requirement: appRequirement),
               "Apple's own app passed as ours")
        let image = root.appendingPathComponent("unsigned.dmg")
        let imageSource = root.appendingPathComponent("image-source")
        makeApp(at: imageSource.appendingPathComponent("Rustkey.app"), version: "0.6.0", marker: "from image")
        expect(shell("/usr/bin/hdiutil", ["create", "-quiet", "-srcfolder", imageSource.path, "-format", "UDZO", image.path]) == 0,
               "making the fixture image")
        expect(!UpdateInstall.isValid(image, requirement: imageRequirement), "an unsigned disk image passed")

        // AC-004: only the offered version, read from a real bundle, never through a link.
        expect(UpdateInstall.appVersion(unsigned) == "0.6.0", "app version: \(String(describing: UpdateInstall.appVersion(unsigned)))")
        let link = root.appendingPathComponent("link/Rustkey.app")
        try? files.createDirectory(at: link.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? files.createSymbolicLink(at: link, withDestinationURL: unsigned)
        expect(UpdateInstall.appVersion(link) == nil, "a symbolic link read as an app")
        expect(UpdateInstall.appVersion(root.appendingPathComponent("missing.app")) == nil, "a missing app has a version")

        // The live mount, copy and unmount work on a real image.
        let mountPoint = root.appendingPathComponent("mount")
        try? files.createDirectory(at: mountPoint, withIntermediateDirectories: true)
        if UpdateInstall.mount(image, at: mountPoint) {
            let copied = root.appendingPathComponent("copied/Rustkey.app")
            try? files.createDirectory(at: copied.deletingLastPathComponent(), withIntermediateDirectories: true)
            expect(UpdateInstall.copy(mountPoint.appendingPathComponent("Rustkey.app"), to: copied), "copying out of the image")
            expect(marker(copied) == "from image", "copied marker: \(String(describing: marker(copied)))")
            UpdateInstall.unmount(mountPoint)
            expect(!files.fileExists(atPath: mountPoint.appendingPathComponent("Rustkey.app").path), "the image is still mounted")
        } else {
            expect(false, "mounting the fixture image")
        }

        // AC-007, AC-008: which copies may update themselves.
        let applications = root.appendingPathComponent("Applications")
        let installed = applications.appendingPathComponent("Rustkey.app")
        makeApp(at: installed, version: "0.5.3", marker: "old")
        let brewless = [root.appendingPathComponent("no-brew")]
        expect(UpdateInstall.route(bundle: installed, team: "ABCDE12345", homebrewPrefixes: brewless) == .install,
               "a writable signed copy: \(UpdateInstall.route(bundle: installed, team: "ABCDE12345", homebrewPrefixes: brewless))")
        let brew = root.appendingPathComponent("brew")
        try? files.createDirectory(at: brew.appendingPathComponent("Caskroom/rustkey/0.5.3"), withIntermediateDirectories: true)
        expect(UpdateInstall.route(bundle: installed, team: "ABCDE12345", homebrewPrefixes: brewless + [brew],
                                   homebrewApps: [installed]) == .homebrew,
               "a Homebrew install updates itself")
        // The cask installed its own copy; a DMG copy elsewhere on the same Mac still updates itself.
        let elsewhere = root.appendingPathComponent("Elsewhere/Rustkey.app")
        makeApp(at: elsewhere, version: "0.5.3", marker: "elsewhere")
        expect(UpdateInstall.route(bundle: elsewhere, team: "ABCDE12345", homebrewPrefixes: [brew],
                                   homebrewApps: [installed]) == .install,
               "a DMG copy beside a Homebrew install: \(UpdateInstall.route(bundle: elsewhere, team: "ABCDE12345", homebrewPrefixes: [brew], homebrewApps: [installed]))")
        expect(UpdateInstall.homebrewApps.map(\.path) == ["/Applications/Rustkey.app",
                                                          files.homeDirectoryForCurrentUser.appendingPathComponent("Applications/Rustkey.app").path],
               "where the cask installs: \(UpdateInstall.homebrewApps)")
        expect(UpdateInstall.route(bundle: installed, team: nil, homebrewPrefixes: brewless) == .download,
               "a copy without a team updates itself")
        let translocated = root.appendingPathComponent("AppTranslocation/X/d/Rustkey.app")
        makeApp(at: translocated, version: "0.5.3", marker: "translocated")
        expect(UpdateInstall.route(bundle: translocated, team: "ABCDE12345", homebrewPrefixes: brewless) == .download,
               "a translocated copy updates itself")
        let locked = root.appendingPathComponent("Locked")
        makeApp(at: locked.appendingPathComponent("Rustkey.app"), version: "0.5.3", marker: "locked")
        try? files.setAttributes([.posixPermissions: 0o555], ofItemAtPath: locked.path)
        expect(UpdateInstall.route(bundle: locked.appendingPathComponent("Rustkey.app"), team: "ABCDE12345", homebrewPrefixes: brewless) == .download,
               "a copy in a read-only folder updates itself")
        try? files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: locked.path)
        let lockedBundle = root.appendingPathComponent("LockedBundle/Rustkey.app")
        makeApp(at: lockedBundle, version: "0.5.3", marker: "locked bundle")
        try? files.setAttributes([.posixPermissions: 0o555], ofItemAtPath: lockedBundle.path)
        expect(UpdateInstall.route(bundle: lockedBundle, team: "ABCDE12345", homebrewPrefixes: brewless) == .download,
               "a read-only bundle updates itself")
        try? files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: lockedBundle.path)
        if UpdateInstall.mount(image, at: mountPoint) {
            expect(UpdateInstall.route(bundle: mountPoint.appendingPathComponent("Rustkey.app"), team: "ABCDE12345", homebrewPrefixes: brewless) == .download,
                   "a copy on a read-only image updates itself")
            UpdateInstall.unmount(mountPoint)
        }

        // AC-005: the swap puts the new copy at the path and the old one where the new one was.
        let staged = root.appendingPathComponent("staged/Rustkey.app")
        makeApp(at: staged, version: "0.6.0", marker: "new")
        do {
            try UpdateInstall.swap(staged, with: installed)
            expect(marker(installed) == "new", "after the swap the path holds \(String(describing: marker(installed)))")
            expect(marker(staged) == "old", "after the swap the old copy is \(String(describing: marker(staged)))")
        } catch {
            expect(false, "swap: \(error)")
        }
        do {
            try UpdateInstall.swap(root.appendingPathComponent("nothing.app"), with: installed)
            expect(false, "a swap with nothing succeeded")
        } catch {
            expect(marker(installed) == "new", "a failed swap changed the installed app")
        }

        // The whole flow, with the network, the image and the signature checks faked.
        struct Run {
            var downloads: [URLRequest] = []
            var mounted: [URL] = []
            var unmounted: [URL] = []
            var verifiedApps: [(URL, String)] = []
            var relaunched = 0
            var phases: [UpdateInstallPhase] = []
            var result: Bool?
        }
        func flow(
            _ label: String,
            download: Result<Data, Error> = .success(Data("image".utf8)),
            imageValid: Bool = true,
            mounts: Bool = true,
            imageHoldsApp: Bool = true,
            appValid: Bool = true,
            copies: Bool = true,
            imageVersion: String = "0.6.0",
            unmount: ((URL) -> Void)? = nil
        ) -> (Run, URL, URL) {
            let folder = root.appendingPathComponent("flow-\(label.replacingOccurrences(of: " ", with: "-"))")
            let app = folder.appendingPathComponent("Applications/Rustkey.app")
            makeApp(at: app, version: "0.5.3", marker: "old")
            let work = folder.appendingPathComponent("work")
            var run = Run()
            let steps = UpdateInstaller.Steps(
                download: { request, _, target, done in
                    run.downloads.append(request)
                    switch download {
                    case .success(let data):
                        try? files.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
                        try? data.write(to: target)
                        done(.success(target))
                    case .failure(let error):
                        done(.failure(error))
                    }
                },
                verifyImage: { _ in imageValid },
                mount: { _, point in
                    guard mounts else { return false }
                    run.mounted.append(point)
                    if imageHoldsApp {
                        makeApp(at: point.appendingPathComponent("Rustkey.app"), version: imageVersion, marker: "new")
                    }
                    return true
                },
                unmount: { point in
                    run.unmounted.append(point)
                    unmount?(point)
                },
                copy: { from, to in copies && (try? files.copyItem(at: from, to: to)) != nil },
                verifyApp: { url, version in
                    run.verifiedApps.append((url, version))
                    return appValid
                },
                relaunch: { run.relaunched += 1 }
            )
            let installer = UpdateInstaller(installed: app, work: work, steps: steps)
            installer.install(version: "0.6.0", progress: { run.phases.append($0) }) { run.result = $0 }
            waitFor { run.result != nil }
            return (run, app, folder)
        }

        // AC-005: success swaps, cleans up and relaunches.
        do {
            let (run, app, folder) = flow("success")
            expect(run.result == true, "success result: \(String(describing: run.result))")
            expect(run.downloads.map { $0.url?.absoluteString } == ["https://github.com/bigin-guild/rustkey/releases/download/v0.6.0/Rustkey.dmg"],
                   "downloads: \(run.downloads.map { $0.url?.absoluteString })")
            expect(marker(app) == "new", "installed after success: \(String(describing: marker(app)))")
            expect(run.verifiedApps.first?.1 == "0.6.0", "the app was checked against \(String(describing: run.verifiedApps.first?.1))")
            let staging = app.deletingLastPathComponent().appendingPathComponent(".rustkey-update").path
            expect(run.verifiedApps.first.map { $0.0.deletingLastPathComponent().path == staging } == true,
                   "the app checked was not the staged copy: \(String(describing: run.verifiedApps.first?.0))")
            expect(run.relaunched == 1, "relaunched \(run.relaunched) times")
            expect(run.unmounted == run.mounted, "unmounted \(run.unmounted), mounted \(run.mounted)")
            expect(run.phases == [.downloading, .installing], "phases: \(run.phases)")
            let leftovers = (try? files.contentsOfDirectory(atPath: app.deletingLastPathComponent().path)) ?? []
            expect(leftovers == ["Rustkey.app"], "left beside the app: \(leftovers)")
            expect(!files.fileExists(atPath: folder.appendingPathComponent("work").path), "the work folder was left")
        }

        // AC-004, AC-006: every failure keeps the old app, unmounts and cleans up, and never relaunches.
        let failing: [(String, () -> (Run, URL, URL))] = [
            ("network error", { flow("network error", download: .failure(URLError(.notConnectedToInternet))) }),
            ("image refused", { flow("image refused", imageValid: false) }),
            ("mount fails", { flow("mount fails", mounts: false) }),
            ("no app in image", { flow("no app in image", imageHoldsApp: false) }),
            ("app refused", { flow("app refused", appValid: false) }),
            ("copy fails", { flow("copy fails", copies: false) }),
            // Checked by the installer itself, whatever the signature check says.
            ("older version in image", { flow("older version in image", imageVersion: "0.5.9") }),
            ("newer version in image", { flow("newer version in image", imageVersion: "0.7.0") }),
        ]
        for (label, make) in failing {
            let (run, app, folder) = make()
            expect(run.result == false, "\(label) result: \(String(describing: run.result))")
            expect(marker(app) == "old", "\(label) changed the installed app: \(String(describing: marker(app)))")
            expect(run.relaunched == 0, "\(label) relaunched")
            expect(run.unmounted == run.mounted,
                   "\(label) unmounted \(run.unmounted), mounted \(run.mounted)")
            let leftovers = (try? files.contentsOfDirectory(atPath: app.deletingLastPathComponent().path)) ?? []
            expect(leftovers == ["Rustkey.app"], "\(label) left beside the app: \(leftovers)")
            expect(!files.fileExists(atPath: folder.appendingPathComponent("work").path), "\(label) left the work folder")
        }
        // A refused image is never mounted.
        expect(flow("image never mounted", imageValid: false).0.mounted.isEmpty, "a refused image was mounted")

        // A staging folder a killed update left behind is cleared by the next one.
        do {
            let folder = root.appendingPathComponent("flow-leftover")
            let stale = folder.appendingPathComponent("Applications/.rustkey-update/Rustkey.app")
            makeApp(at: stale, version: "0.6.0", marker: "stale")
            let (run, app, _) = flow("leftover")
            expect(run.result == true, "after a leftover: \(String(describing: run.result))")
            expect(marker(app) == "new", "after a leftover the app is \(String(describing: marker(app)))")
        }

        // A killed update's image still mounted in the work folder is detached by the next one.
        do {
            let folder = root.appendingPathComponent("flow-stale-mount")
            let stalePoint = folder.appendingPathComponent("work/mount")
            try? files.createDirectory(at: stalePoint, withIntermediateDirectories: true)
            expect(UpdateInstall.mount(image, at: stalePoint), "mounting the stale image")
            expect(UpdateInstall.isMountPoint(stalePoint), "a mounted image isn't a mount point")
            let (run, app, _) = flow("stale mount", unmount: { UpdateInstall.unmount($0) })
            expect(run.result == true, "after a stale mount: \(String(describing: run.result))")
            expect(marker(app) == "new", "after a stale mount the app is \(String(describing: marker(app)))")
            expect(!UpdateInstall.isMountPoint(stalePoint), "the stale image is still mounted")
            if UpdateInstall.isMountPoint(stalePoint) {
                UpdateInstall.unmount(stalePoint)
            }
        }
        expect(!UpdateInstall.isMountPoint(root), "a plain folder is a mount point")

        // A link at the mount point is never followed to another volume.
        do {
            let folder = root.appendingPathComponent("flow-mount-link")
            try? files.createDirectory(at: folder.appendingPathComponent("work"), withIntermediateDirectories: true)
            try? files.createSymbolicLink(at: folder.appendingPathComponent("work/mount"), withDestinationURL: URL(fileURLWithPath: "/"))
            expect(!UpdateInstall.isMountPoint(folder.appendingPathComponent("work/mount")), "a link to / is a mount point")
            let (run, app, _) = flow("mount link")
            expect(run.unmounted == run.mounted, "a linked volume was detached: \(run.unmounted)")
            expect(marker(app) == "new", "after a mount link the app is \(String(describing: marker(app)))")
        }

        // A stale image that won't detach stops the attempt before anything else happens.
        do {
            let folder = root.appendingPathComponent("flow-stuck-mount")
            let stuck = folder.appendingPathComponent("work/mount")
            try? files.createDirectory(at: stuck, withIntermediateDirectories: true)
            expect(UpdateInstall.mount(image, at: stuck), "mounting the stuck image")
            let (run, app, _) = flow("stuck mount")
            expect(run.result == false, "an update over a stuck mount: \(String(describing: run.result))")
            expect(run.downloads.isEmpty, "downloaded over a stuck mount")
            expect(marker(app) == "old", "a stuck mount changed the app: \(String(describing: marker(app)))")
            UpdateInstall.unmount(stuck)
        }

        // Only a Developer ID signature gives the running copy a team, so other builds keep the download.
        expect(UpdateInstall.developerTeam(of: adhoc) == nil, "an ad-hoc app has a Developer ID team")
        expect(UpdateInstall.developerTeam(of: unsigned) == nil, "an unsigned app has a Developer ID team")
        expect(UpdateInstall.developerTeam(of: URL(fileURLWithPath: "/System/Applications/Calculator.app")) == nil,
               "Apple's own app has a Developer ID team")
        expect(UpdateInstall.developerID.contains("certificate leaf[field.1.2.840.113635.100.6.1.13] exists"),
               "the Developer ID requirement: \(UpdateInstall.developerID)")

        // Constitution §III: the signature check makes no lookups of its own.
        expect(UpdateInstall.validityFlags.contains(.noNetworkAccess),
               "the signature check may use the network")

        // Redirects go only to GitHub's hosts over HTTPS.
        for (target, allowed) in [
            ("https://github.com/bigin-guild/rustkey/releases/download/v0.6.0/Rustkey.dmg", true),
            ("https://objects.githubusercontent.com/github-production-release-asset/1", true),
            ("https://release-assets.githubusercontent.com/github-production-release-asset/1", true),
            ("http://objects.githubusercontent.com/x", false),
            ("https://githubusercontent.com.evil.example/x", false),
            ("https://evil.example/x", false),
        ] {
            expect(UpdateInstall.allowsRedirect(to: URL(string: target)!) == allowed, "redirect to \(target)")
        }
        if let elsewhere = FileServer(body: Data("elsewhere".utf8)),
           let redirecting = FileServer(body: Data(), status: "302 Found", headers: ["Location": elsewhere.url.absoluteString]) {
            var result: Result<URL, Error>?
            let target = root.appendingPathComponent("redirected.dmg")
            UpdateInstall.liveDownload(UpdateInstall.request(redirecting.url), maxBytes: 1024, to: target) { result = $0 }
            waitFor { result != nil }
            if case .success? = result {
                expect(false, "a redirect to plain HTTP was followed")
            }
            expect(elsewhere.request.isEmpty, "the redirect target was contacted")
        } else {
            expect(false, "the redirect servers did not start")
        }

        if failures > 0 {
            exit(1)
        }
        print("update install tests: all cases pass")
    }
}

/// Serves one HTTP reply with `body` on 127.0.0.1 and keeps the raw request it received.
final class FileServer {
    let url: URL
    private let lock = NSLock()
    private var received = ""

    var request: String {
        lock.lock()
        defer { lock.unlock() }
        return received
    }

    init?(body: Data, status: String = "200 OK", headers: [String: String] = [:]) {
        let fd = Darwin.socket(AF_INET, SOCK_STREAM, 0)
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
        url = URL(string: "http://127.0.0.1:\(UInt16(bigEndian: address.sin_port))/bigin-guild/rustkey/releases/download/v0.6.0/Rustkey.dmg")!
        Thread.detachNewThread { [self] in
            let client = accept(fd, nil, nil)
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
            let extra = headers.map { "\($0.key): \($0.value)\r\n" }.joined()
            let head = "HTTP/1.1 \(status)\r\n\(extra)Content-Type: application/octet-stream\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
            let reply = Data(head.utf8) + body
            reply.withUnsafeBytes { _ = write(client, $0.baseAddress, reply.count) }
            close(client)
            close(fd)
        }
    }
}
