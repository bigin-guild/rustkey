import Foundation

/// How this copy gets a newer version: it replaces itself, Homebrew upgrades it, or the user downloads it.
enum UpdateRoute: Equatable {
    case install
    case homebrew
    case download
}

enum UpdateStatus: Equatable {
    case idle
    case checking
    case upToDate(String)
    case available(String)
    case failed
    case downloading(String)
    case installing(String)
    case installFailed(String)
    case installed(String)

    static let dailyToggle = NSLocalizedString("Check for updates daily", comment: "Settings toggle")

    var message: String {
        switch self {
        case .idle: return ""
        case .checking: return NSLocalizedString("Checking…", comment: "")
        case .upToDate(let version): return String(format: NSLocalizedString("Rustkey %@ is the latest version.", comment: ""), version)
        case .available(let version): return String(format: NSLocalizedString("Rustkey %@ is available.", comment: ""), version)
        case .failed: return NSLocalizedString("Couldn't check for updates. Try again later.", comment: "")
        case .downloading(let version): return String(format: NSLocalizedString("Downloading Rustkey %@…", comment: ""), version)
        case .installing(let version): return String(format: NSLocalizedString("Installing Rustkey %@…", comment: ""), version)
        case .installFailed: return NSLocalizedString("Couldn't install the update. Download it instead.", comment: "")
        case .installed(let version): return String(format: NSLocalizedString("Rustkey %@ is installed. Restart Rustkey to finish.", comment: ""), version)
        }
    }

    static let updateNow = NSLocalizedString("Update Now", comment: "Settings → General, installs the newer version")

    /// The version on offer while nothing is running: found by a check, or left after a failed install.
    var offered: String? {
        switch self {
        case .available(let version), .installFailed(let version): return version
        default: return nil
        }
    }

    var announcement: String? {
        self == .idle ? nil : message
    }

    var downloadLabel: String? {
        guard let version = offered else {
            return nil
        }
        return String(format: NSLocalizedString("Download Rustkey %@", comment: ""), version)
    }

    // Built from the parsed version, so nothing from the reply becomes a URL as-is.
    var download: URL? {
        guard let version = offered else {
            return nil
        }
        return URL(string: "https://github.com/bigin-guild/rustkey/releases/tag/v\(version)")
    }
}

/// The Homebrew way to update: the command General shows and copies, and the script its
/// "Update in Terminal" button opens. `brew update` comes first because `brew upgrade`
/// refreshes taps only once its auto-update interval has passed.
enum HomebrewUpdate {
    static let prompt = NSLocalizedString("Installed with Homebrew?", comment: "Settings → General, above the update command")
    static let command = "brew update && brew upgrade --cask rustkey"
    static let scriptName = "Rustkey Update.command"

    /// The cask quits Rustkey while it upgrades, so the script opens it again. The PATH covers
    /// both Homebrew prefixes in case the user's shell profile doesn't set it.
    static var script: String {
        """
        #!/bin/sh
        PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
        echo '$ \(command)'
        \(command) && open -b dev.rustkey.app

        """
    }

    /// Terminal runs a `.command` file it is asked to open, so no Automation permission is
    /// needed. Each call replaces the file from the last one.
    static func writeScript(in folder: URL) throws -> URL {
        let file = folder.appendingPathComponent(scriptName)
        try Data(script.utf8).write(to: file, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: file.path)
        return file
    }
}

/// The menu's offer of a newer version, the same link General shows.
struct UpdateNotice: Equatable {
    let title: String
    let url: URL
    /// Whether the item starts the update instead of opening the release page.
    var installs = false

    static func menuItem(for status: UpdateStatus, installs: Bool = false) -> UpdateNotice? {
        guard let title = status.downloadLabel, let url = status.download, let version = status.offered else {
            return nil
        }
        if installs {
            return UpdateNotice(title: String(format: NSLocalizedString("Update to Rustkey %@", comment: "Menu item"), version),
                                url: url, installs: true)
        }
        return UpdateNotice(title: title, url: url)
    }
}

/// Asks GitHub for the latest release when `check()` is called, or once a day while the user
/// has turned the daily check on: constitution §III allows this one request.
final class UpdateChecker: ObservableObject {
    typealias Fetch = (URLRequest, @escaping (Data?, URLResponse?, Error?) -> Void) -> Void
    /// Installs a version: calls the first closure once the download is done, the second with the result (on the main queue).
    typealias Install = (String, @escaping () -> Void, @escaping (Bool) -> Void) -> Void

    static let latestRelease = URL(string: "https://api.github.com/repos/bigin-guild/rustkey/releases/latest")!
    static let dailyInterval: TimeInterval = 24 * 60 * 60

    @Published private(set) var status: UpdateStatus = .idle
    @Published private(set) var checksDaily: Bool
    private let installed: String?
    private let endpoint: URL
    // nil keeps the setting and the last check in memory only.
    private let defaults: UserDefaults?
    private let now: () -> Date
    private let fetch: Fetch
    private let routeOf: () -> UpdateRoute
    // Worked out only once a newer version is on offer: it checks the app's signature.
    private(set) lazy var route: UpdateRoute = routeOf()
    private let install: Install?

    init(
        installed: String?,
        endpoint: URL = UpdateChecker.latestRelease,
        defaults: UserDefaults? = nil,
        now: @escaping () -> Date = Date.init,
        route: @autoclosure @escaping () -> UpdateRoute = .download,
        install: Install? = nil,
        fetch: @escaping Fetch
    ) {
        self.installed = installed
        routeOf = route
        self.install = install
        self.endpoint = endpoint
        self.defaults = defaults
        self.now = now
        self.fetch = fetch
        checksDaily = defaults?.bool(forKey: "rustkey.dailyUpdateCheck") ?? false
        lastCheck = defaults?.object(forKey: "rustkey.lastUpdateCheck") as? Date
        // A newer version found earlier stays on offer until a check says otherwise.
        if let known = defaults?.string(forKey: "rustkey.latestKnownVersion"),
           let latest = Self.version(known),
           let installed, let current = Self.version(installed),
           current.lexicographicallyPrecedes(latest) {
            status = .available(known)
        }
    }

    private var lastCheck: Date? {
        didSet {
            defaults?.set(lastCheck, forKey: "rustkey.lastUpdateCheck")
        }
    }

    /// Whether the user started the current check, so only its result is read aloud.
    private(set) var announcesResult = false

    /// Off by default; turning it on checks at once if no check happened in the last day.
    func setChecksDaily(_ on: Bool) {
        checksDaily = on
        defaults?.set(on, forKey: "rustkey.dailyUpdateCheck")
        checkIfDue()
    }

    /// Checks only while the daily check is on and a day has passed since the last check,
    /// whatever its result, so a failure isn't retried until the next day.
    func checkIfDue() {
        guard checksDaily else {
            return
        }
        if let lastCheck {
            // A clock set back would otherwise wait out the gap.
            if lastCheck > now() {
                self.lastCheck = now()
                return
            }
            if now().timeIntervalSince(lastCheck) < Self.dailyInterval {
                return
            }
        }
        run(announced: false)
    }

    /// A session made per check and closed after it: ephemeral, so no cookies and no cache.
    static func live(
        installed: String? = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
        endpoint: URL = UpdateChecker.latestRelease,
        defaults: UserDefaults? = .standard,
        route: @autoclosure @escaping () -> UpdateRoute = .download,
        install: Install? = nil
    ) -> UpdateChecker {
        UpdateChecker(installed: installed, endpoint: endpoint, defaults: defaults, route: route(), install: install) { request, done in
            let session = URLSession(configuration: .ephemeral)
            session.dataTask(with: request, completionHandler: done).resume()
            session.finishTasksAndInvalidate()
        }
    }

    var canCheck: Bool {
        switch status {
        case .checking, .downloading, .installing, .installed: return false
        default: return true
        }
    }

    /// Only a fresh offer: after a failed install the user downloads instead.
    var canUpdate: Bool {
        guard case .available = status, install != nil, route == .install else {
            return false
        }
        return true
    }

    /// Shown, disabled, while the update it started runs, so focus stays where the user clicked.
    var showsUpdateNow: Bool {
        switch status {
        case .available, .downloading, .installing: return install != nil && route == .install
        default: return false
        }
    }

    /// Installed, but the relaunch didn't happen.
    var needsRestart: Bool {
        if case .installed = status {
            return true
        }
        return false
    }

    var showsHomebrewFooter: Bool {
        route != .install
    }

    func update() {
        guard canUpdate, let install, case .available(let version) = status else {
            return
        }
        announcesResult = true
        status = .downloading(version)
        install(version, { [weak self] in
            self?.status = .installing(version)
        }, { [weak self] installed in
            self?.status = installed ? .installed(version) : .installFailed(version)
        })
    }

    func check() {
        run(announced: true)
    }

    private func run(announced: Bool) {
        guard canCheck else {
            return
        }
        announcesResult = announced
        guard let installed, let current = Self.version(installed) else {
            status = .failed
            return
        }
        let before = status
        status = .checking
        lastCheck = now()
        var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.httpMethod = "GET"
        request.httpShouldHandleCookies = false
        // GitHub refuses a request without a User-Agent.
        request.setValue("Rustkey", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        // Without it the system sends the Mac's preferred languages.
        request.setValue("en", forHTTPHeaderField: "Accept-Language")
        fetch(request) { [weak self] data, response, error in
            let result = Self.result(installed: installed, current: current, data: data, response: response, error: error)
            if Thread.isMainThread {
                self?.finish(result, before: before, announced: announced)
            } else {
                DispatchQueue.main.async { self?.finish(result, before: before, announced: announced) }
            }
        }
    }

    private func finish(_ result: UpdateStatus, before: UpdateStatus, announced: Bool) {
        switch result {
        case .available(let version):
            defaults?.set(version, forKey: "rustkey.latestKnownVersion")
        case .upToDate:
            defaults?.removeObject(forKey: "rustkey.latestKnownVersion")
        default:
            // A failed automatic check keeps the offer it can't confirm or deny.
            if !announced, before.offered != nil {
                status = before
                return
            }
        }
        status = result
    }

    private static func result(
        installed: String,
        current: [Int],
        data: Data?,
        response: URLResponse?,
        error: Error?
    ) -> UpdateStatus {
        guard error == nil,
              (response as? HTTPURLResponse)?.statusCode == 200,
              let data,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String,
              tag.hasPrefix("v"),
              let latest = version(String(tag.dropFirst())) else {
            return .failed
        }
        let name = latest.map(String.init).joined(separator: ".")
        return latest.lexicographicallyPrecedes(current) || latest == current ? .upToDate(installed) : .available(name)
    }

    /// `<major>.<minor>.<patch>` as three numbers; anything else is nil.
    static func version(_ text: String) -> [Int]? {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3 else {
            return nil
        }
        var numbers: [Int] = []
        for part in parts {
            guard !part.isEmpty, part.allSatisfy({ $0.isASCII && $0.isNumber }), let number = Int(part) else {
                return nil
            }
            numbers.append(number)
        }
        return numbers
    }
}
