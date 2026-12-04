import Foundation

enum UpdateStatus: Equatable {
    case idle
    case checking
    case upToDate(String)
    case available(String)
    case failed

    static let homebrewHint = "Installed with Homebrew? Run brew upgrade --cask rustkey."

    var message: String {
        switch self {
        case .idle: return ""
        case .checking: return "Checking…"
        case .upToDate(let version): return "Rustkey \(version) is the latest version."
        case .available(let version): return "Rustkey \(version) is available."
        case .failed: return "Couldn't check for updates. Try again later."
        }
    }

    var announcement: String? {
        self == .idle ? nil : message
    }

    var downloadLabel: String? {
        guard case .available(let version) = self else {
            return nil
        }
        return "Download Rustkey \(version)"
    }

    // Built from the parsed version, so nothing from the reply becomes a URL as-is.
    var download: URL? {
        guard case .available(let version) = self else {
            return nil
        }
        return URL(string: "https://github.com/bigin-io/rustkey/releases/tag/v\(version)")
    }
}

/// Asks GitHub for the latest release, only when `check()` is called: constitution §III allows this one request.
final class UpdateChecker: ObservableObject {
    typealias Fetch = (URLRequest, @escaping (Data?, URLResponse?, Error?) -> Void) -> Void

    static let latestRelease = URL(string: "https://api.github.com/repos/bigin-io/rustkey/releases/latest")!

    @Published private(set) var status: UpdateStatus = .idle
    private let installed: String?
    private let endpoint: URL
    private let fetch: Fetch

    init(installed: String?, endpoint: URL = UpdateChecker.latestRelease, fetch: @escaping Fetch) {
        self.installed = installed
        self.endpoint = endpoint
        self.fetch = fetch
    }

    /// A session made per click and closed after it: ephemeral, so no cookies and no cache.
    static func live(
        installed: String? = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
        endpoint: URL = UpdateChecker.latestRelease
    ) -> UpdateChecker {
        UpdateChecker(installed: installed, endpoint: endpoint) { request, done in
            let session = URLSession(configuration: .ephemeral)
            session.dataTask(with: request, completionHandler: done).resume()
            session.finishTasksAndInvalidate()
        }
    }

    var canCheck: Bool {
        status != .checking
    }

    func check() {
        guard canCheck else {
            return
        }
        guard let installed, let current = Self.version(installed) else {
            status = .failed
            return
        }
        status = .checking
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
                self?.status = result
            } else {
                DispatchQueue.main.async { self?.status = result }
            }
        }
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
