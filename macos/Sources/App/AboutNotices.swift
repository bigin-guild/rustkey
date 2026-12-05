import Foundation

/// The licence texts `scripts/build.sh` copies into the bundle's Resources.
enum AboutNotices {
    case license
    case acknowledgements

    /// nil when the bundle lacks the file, as a bare `swiftc` build does.
    func url(in bundle: Bundle) -> URL? {
        switch self {
        case .license:
            return bundle.url(forResource: "LICENSE", withExtension: nil)
        case .acknowledgements:
            return bundle.url(forResource: "ATTRIBUTION", withExtension: "md")
        }
    }
}
