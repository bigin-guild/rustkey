import Foundation

@main
struct AboutNoticesTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func main() {
        noticesResolveInsideTheBundle()
        if failures > 0 {
            exit(1)
        }
        print("about notices tests: all cases pass")
    }

    static func makeBundle(with files: [String]) -> Bundle {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("about-notices-\(UUID().uuidString).app")
        let resources = root.appendingPathComponent("Contents/Resources")
        try! FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
        for file in files {
            try! Data("notice".utf8).write(to: resources.appendingPathComponent(file))
        }
        return Bundle(url: root)!
    }

    static func noticesResolveInsideTheBundle() {
        let full = makeBundle(with: ["LICENSE", "ATTRIBUTION.md"])
        let license = AboutNotices.license.url(in: full)
        let acknowledgements = AboutNotices.acknowledgements.url(in: full)
        expect(license?.lastPathComponent == "LICENSE", "license: \(String(describing: license))")
        expect(acknowledgements?.lastPathComponent == "ATTRIBUTION.md", "acknowledgements: \(String(describing: acknowledgements))")
        expect(license?.path.hasPrefix(full.bundlePath) == true, "license outside the bundle: \(String(describing: license))")

        let empty = makeBundle(with: [])
        expect(AboutNotices.license.url(in: empty) == nil, "license found in an empty bundle")
        expect(AboutNotices.acknowledgements.url(in: empty) == nil, "acknowledgements found in an empty bundle")
    }
}
