import Foundation
import Security

enum UpdateInstallPhase: Equatable {
    case downloading
    case installing
}

/// The pieces of an in-place update: the one download request, Apple's code-signature check, the
/// disk image, and the atomic swap. Constitution §III allows the download only on the user's click.
enum UpdateInstall {
    static let releases = URL(string: "https://github.com/bigin-guild/rustkey/releases/download/")!
    static let maxBytes = 200 * 1024 * 1024
    static let homebrewPrefixes = ["/opt/homebrew", "/usr/local"].map { URL(fileURLWithPath: $0, isDirectory: true) }
    // Where the cask puts the app (`--appdir` aside).
    static let homebrewApps = [URL(fileURLWithPath: "/Applications/Rustkey.app"),
                               FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications/Rustkey.app")]
    // A sibling of the installed app, so the swap is a rename on one volume.
    static let stagingName = ".rustkey-update"

    /// Built from the version the check parsed, so nothing from the network becomes a URL as-is.
    static func downloadURL(version: String, releases: URL = releases) -> URL {
        releases.appendingPathComponent("v\(version)").appendingPathComponent("Rustkey.dmg")
    }

    static func request(_ url: URL) -> URLRequest {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 120)
        request.httpMethod = "GET"
        request.httpShouldHandleCookies = false
        request.setValue("Rustkey", forHTTPHeaderField: "User-Agent")
        request.setValue("application/octet-stream", forHTTPHeaderField: "Accept")
        // Without it the system sends the Mac's preferred languages.
        request.setValue("en", forHTTPHeaderField: "Accept-Language")
        return request
    }

    /// Downloads to `target` in an ephemeral session, refusing a non-200 reply or more than `maxBytes`; calls `done` on the main queue.
    static func liveDownload(_ request: URLRequest, maxBytes: Int, to target: URL, done: @escaping (Result<URL, Error>) -> Void) {
        let limit = DownloadLimit(maxBytes: maxBytes, target: target) { result in
            DispatchQueue.main.async { done(result) }
        }
        let session = URLSession(configuration: .ephemeral, delegate: limit, delegateQueue: nil)
        session.downloadTask(with: request).resume()
        session.finishTasksAndInvalidate()
    }

    /// GitHub answers the download with a redirect to its release-asset host; nothing else is followed.
    static func allowsRedirect(to url: URL) -> Bool {
        guard url.scheme == "https", let host = url.host?.lowercased() else {
            return false
        }
        return host == "github.com" || host.hasSuffix(".githubusercontent.com")
    }

    /// Only a writable copy outside Homebrew, signed by a team, replaces itself.
    static func route(bundle: URL, team: String?, homebrewPrefixes: [URL] = homebrewPrefixes,
                      homebrewApps: [URL] = homebrewApps) -> UpdateRoute {
        let files = FileManager.default
        // `brew` would still list the old version if Rustkey replaced the cask's copy; another copy is the user's own.
        let caskCopy = homebrewApps.contains { $0.standardizedFileURL.path == bundle.standardizedFileURL.path }
        if caskCopy, homebrewPrefixes.contains(where: { files.fileExists(atPath: $0.appendingPathComponent("Caskroom/rustkey").path) }) {
            return .homebrew
        }
        guard team != nil, !bundle.path.contains("/AppTranslocation/"),
              (try? bundle.resourceValues(forKeys: [.volumeIsReadOnlyKey]))?.volumeIsReadOnly == false,
              files.isWritableFile(atPath: bundle.deletingLastPathComponent().path),
              files.isWritableFile(atPath: bundle.path) else {
            return .download
        }
        return .install
    }

    static func requirement(team: String, app: Bool) -> String {
        let signer = #"anchor apple generic and certificate leaf[subject.OU] = "\#(team)" and notarized"#
        return app ? signer + #" and identifier "dev.rustkey.app""# : signer
    }

    static func isValid(_ url: URL, requirement: String) -> Bool {
        var code: SecStaticCode?
        var compiled: SecRequirement?
        guard SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess, let code,
              SecRequirementCreateWithString(requirement as CFString, [], &compiled) == errSecSuccess, let compiled else {
            return false
        }
        return SecStaticCodeCheckValidity(code, validityFlags, compiled) == errSecSuccess
    }

    // Both release artifacts carry a stapled ticket, so the check needs no lookup (constitution §III).
    static let validityFlags = SecCSFlags(rawValue: kSecCSStrictValidate | kSecCSCheckAllArchitectures
                                                     | kSecCSCheckNestedCode).union(.noNetworkAccess)

    /// Signed with a Developer ID Application certificate, as `scripts/sign.sh` signs a release.
    static let developerID = "anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists"
        + " and certificate leaf[field.1.2.840.113635.100.6.1.13] exists"

    /// A real bundle's version; nil for a link, a file or a bundle without one.
    static func appVersion(_ app: URL) -> String? {
        guard let values = try? app.resourceValues(forKeys: [.isSymbolicLinkKey, .isDirectoryKey]),
              values.isSymbolicLink == false, values.isDirectory == true,
              let plist = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist")) else {
            return nil
        }
        return plist["CFBundleShortVersionString"] as? String
    }

    /// The running app's Team ID; nil unless it is signed with a Developer ID, so a local build can't update itself.
    static let signedTeam = runningTeam()

    static func runningTeam() -> String? {
        // The running code's signature, which the kernel already validated: re-hashing the bundle on disk costs
        // 30–60 ms on the main thread at launch, while the event tap is live.
        var code: SecCode?
        var compiled: SecRequirement?
        var staticCode: SecStaticCode?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecRequirementCreateWithString(developerID as CFString, [], &compiled) == errSecSuccess, let compiled,
              SecCodeCheckValidity(code, [], compiled) == errSecSuccess,
              SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode else {
            return nil
        }
        return team(of: staticCode)
    }

    /// The same answer for a bundle on disk.
    static func developerTeam(of bundle: URL) -> String? {
        var staticCode: SecStaticCode?
        guard isValid(bundle, requirement: developerID),
              SecStaticCodeCreateWithPath(bundle as CFURL, [], &staticCode) == errSecSuccess, let staticCode else {
            return nil
        }
        return team(of: staticCode)
    }

    private static func team(of staticCode: SecStaticCode) -> String? {
        var info: CFDictionary?
        guard SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let team = (info as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String,
              // It goes into a requirement string, so only the characters a Team ID has.
              !team.isEmpty, team.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else {
            return nil
        }
        return team
    }

    static func mount(_ image: URL, at point: URL) -> Bool {
        run("/usr/bin/hdiutil", ["attach", "-quiet", "-nobrowse", "-readonly", "-noautoopen", "-mountpoint", point.path, image.path])
    }

    static func isMountPoint(_ url: URL) -> Bool {
        // A link planted there could point at another volume, which must never be detached.
        if (try? url.resourceValues(forKeys: [.isSymbolicLinkKey]))?.isSymbolicLink != false {
            return false
        }
        var info = statfs()
        // realpath, since Foundation's own resolving turns /private/var back into /var, unlike the mount table.
        guard statfs(url.path, &info) == 0, let resolved = realpath(url.path, nil) else {
            return false
        }
        defer { free(resolved) }
        let mounted = withUnsafeBytes(of: info.f_mntonname) { String(decoding: $0.prefix(while: { $0 != 0 }), as: UTF8.self) }
        return mounted == String(cString: resolved)
    }

    static func unmount(_ point: URL) {
        _ = run("/usr/bin/hdiutil", ["detach", "-quiet", "-force", point.path])
    }

    static func copy(_ app: URL, to target: URL) -> Bool {
        run("/usr/bin/ditto", [app.path, target.path])
    }

    /// One `rename` that exchanges the two paths: a kill at any moment leaves a whole app at `installed`.
    static func swap(_ staged: URL, with installed: URL) throws {
        guard renamex_np(staged.path, installed.path, UInt32(RENAME_SWAP)) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
    }

    private static func run(_ executable: String, _ arguments: [String]) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return false
        }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }
}

private final class DownloadLimit: NSObject, URLSessionDownloadDelegate {
    private let maxBytes: Int
    private let target: URL
    private let done: (Result<URL, Error>) -> Void
    private var moved: Result<URL, Error>?

    init(maxBytes: Int, target: URL, done: @escaping (Result<URL, Error>) -> Void) {
        self.maxBytes = maxBytes
        self.target = target
        self.done = done
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        guard let url = request.url, UpdateInstall.allowsRedirect(to: url) else {
            moved = .failure(URLError(.badServerResponse))
            task.cancel()
            completionHandler(nil)
            return
        }
        completionHandler(request)
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        if totalBytesWritten > maxBytes || totalBytesExpectedToWrite > maxBytes {
            downloadTask.cancel()
        }
    }

    // The system deletes `location` when this returns, so the file moves here.
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        let size = (try? location.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? Int.max
        guard (downloadTask.response as? HTTPURLResponse)?.statusCode == 200, size <= maxBytes else {
            moved = .failure(URLError(.badServerResponse))
            return
        }
        do {
            try? FileManager.default.removeItem(at: target)
            try FileManager.default.moveItem(at: location, to: target)
            moved = .success(target)
        } catch {
            moved = .failure(error)
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error {
            if case .success(let file)? = moved {
                try? FileManager.default.removeItem(at: file)
            }
            done(.failure(error))
        } else {
            done(moved ?? .failure(URLError(.badServerResponse)))
        }
    }
}

/// Downloads, checks and installs one version in place, then relaunches; every failure keeps the installed app.
final class UpdateInstaller {
    struct Steps {
        var download: (URLRequest, Int, URL, @escaping (Result<URL, Error>) -> Void) -> Void
        var verifyImage: (URL) -> Bool
        var mount: (URL, URL) -> Bool
        var unmount: (URL) -> Void
        var copy: (URL, URL) -> Bool
        var verifyApp: (URL, String) -> Bool
        var relaunch: () -> Void
    }

    private let installed: URL
    private let work: URL
    private let steps: Steps
    private let releases: URL
    private let maxBytes: Int
    private let queue = DispatchQueue(label: "dev.rustkey.update-install")

    init(installed: URL, work: URL, steps: Steps, releases: URL = UpdateInstall.releases, maxBytes: Int = UpdateInstall.maxBytes) {
        self.installed = installed
        self.work = work
        self.steps = steps
        self.releases = releases
        self.maxBytes = maxBytes
    }

    static func live(installed: URL, team: String, relaunch: @escaping () -> Void) -> UpdateInstaller {
        let work = FileManager.default.temporaryDirectory.appendingPathComponent("rustkey-update", isDirectory: true)
        return UpdateInstaller(installed: installed, work: work, steps: Steps(
            download: UpdateInstall.liveDownload,
            verifyImage: { UpdateInstall.isValid($0, requirement: UpdateInstall.requirement(team: team, app: false)) },
            mount: UpdateInstall.mount,
            unmount: UpdateInstall.unmount,
            copy: UpdateInstall.copy,
            // The installer compares the version itself, after this check seals Info.plist.
            verifyApp: { app, _ in UpdateInstall.isValid(app, requirement: UpdateInstall.requirement(team: team, app: true)) },
            relaunch: relaunch
        ))
    }

    /// Reports progress and the result on the main queue.
    func install(version: String, progress: @escaping (UpdateInstallPhase) -> Void, done: @escaping (Bool) -> Void) {
        progress(.downloading)
        let image = work.appendingPathComponent("Rustkey.dmg")
        let request = UpdateInstall.request(UpdateInstall.downloadURL(version: version, releases: releases))
        queue.async { [self] in
            // A killed update may have left its image attached here, which would block the next mount.
            let point = work.appendingPathComponent("mount", isDirectory: true)
            if UpdateInstall.isMountPoint(point) {
                steps.unmount(point)
                guard !UpdateInstall.isMountPoint(point) else {
                    DispatchQueue.main.async { done(false) }
                    return
                }
            }
            try? FileManager.default.removeItem(at: work)
            guard (try? FileManager.default.createDirectory(at: work, withIntermediateDirectories: true,
                                                            attributes: [.posixPermissions: 0o700])) != nil else {
                DispatchQueue.main.async { done(false) }
                return
            }
            steps.download(request, maxBytes, image) { [self] result in
                queue.async { [self] in
                    let installedIt = installFrom(result, version: version, progress: progress)
                    try? FileManager.default.removeItem(at: work)
                    DispatchQueue.main.async { [self] in
                        done(installedIt)
                        if installedIt {
                            steps.relaunch()
                        }
                    }
                }
            }
        }
    }

    private func installFrom(_ result: Result<URL, Error>, version: String, progress: @escaping (UpdateInstallPhase) -> Void) -> Bool {
        guard case .success(let image) = result,
              let size = (try? image.resourceValues(forKeys: [.fileSizeKey]))?.fileSize, size <= maxBytes,
              // Checked before hdiutil parses it.
              steps.verifyImage(image) else {
            return false
        }
        DispatchQueue.main.async { progress(.installing) }
        let point = work.appendingPathComponent("mount", isDirectory: true)
        guard (try? FileManager.default.createDirectory(at: point, withIntermediateDirectories: true)) != nil,
              steps.mount(image, point) else {
            return false
        }
        defer { steps.unmount(point) }
        let staging = installed.deletingLastPathComponent().appendingPathComponent(UpdateInstall.stagingName, isDirectory: true)
        // A killed update may have left one behind.
        try? FileManager.default.removeItem(at: staging)
        guard (try? FileManager.default.createDirectory(at: staging, withIntermediateDirectories: false,
                                                        attributes: [.posixPermissions: 0o700])) != nil else {
            return false
        }
        defer { try? FileManager.default.removeItem(at: staging) }
        let staged = staging.appendingPathComponent("Rustkey.app", isDirectory: true)
        // The staged copy is what gets installed, so that is the copy checked.
        // An older signed build served under a newer tag is refused here.
        guard steps.copy(point.appendingPathComponent("Rustkey.app"), staged),
              steps.verifyApp(staged, version),
              UpdateInstall.appVersion(staged) == version else {
            return false
        }
        do {
            try UpdateInstall.swap(staged, with: installed)
        } catch {
            return false
        }
        return true
    }
}
