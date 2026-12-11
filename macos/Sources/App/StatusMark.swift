import AppKit
import Combine

enum StatusMark {
    static let height: CGFloat = 12

    enum Badge: String, CaseIterable {
        case english = "en"
        case vietnamese = "vi"
        case blocked

        init(mode: InputMode) {
            switch mode {
            case .english: self = .english
            case .vietnamese: self = .vietnamese
            }
        }

        var resource: String { "StatusBadge-\(rawValue)" }
    }

    // A template image, so the menu bar tints the badge for light, dark and
    // the highlighted item; the letters are holes, so they show the bar.
    static func load(from url: URL) -> NSImage? {
        guard let image = NSImage(contentsOf: url), image.size.height > 0 else {
            return nil
        }
        image.isTemplate = true
        image.size = NSSize(width: height * image.size.width / image.size.height, height: height)
        return image
    }

    enum Content {
        case image(NSImage)
        case title(String)
    }

    struct Shown {
        let mode: InputMode
        let block: TypingBlock?
        let content: Content
    }

    // A block shows even with the language badge off: it is why typing stopped.
    static func content(
        for mode: InputMode,
        badges: [Badge: NSImage],
        showBadge: Bool,
        block: TypingBlock? = nil
    ) -> Content {
        if block != nil {
            guard let image = badges[.blocked] else {
                return .title("! " + title(for: mode))
            }
            return .image(image)
        }
        guard showBadge, let badge = badges[Badge(mode: mode)] else {
            return .title(title(for: mode))
        }
        return .image(badge)
    }

    // @Published emits before the property is set, so the content is built
    // from the emitted values, never from the state's properties.
    static func contents(
        of state: AppState,
        blocks: AnyPublisher<TypingBlock?, Never>,
        badges: [Badge: NSImage]
    ) -> AnyPublisher<Shown, Never> {
        state.$mode.combineLatest(state.$showMark, blocks)
            .map { mode, showBadge, block in
                Shown(mode: mode, block: block, content: content(for: mode, badges: badges, showBadge: showBadge, block: block))
            }
            .eraseToAnyPublisher()
    }

    static func title(for mode: InputMode) -> String {
        AppState.statusTitle(for: mode)
    }

    static func accessibilityLabel(for mode: InputMode, block: TypingBlock?) -> String {
        block?.accessibilityLabel ?? AppState.statusAccessibilityLabel(for: mode)
    }
}

/// Whether Rustkey can type, read again on each `refresh()`.
final class TypingBlockMonitor {
    @Published private(set) var block: TypingBlock?
    private let trusted: () -> Bool
    private let secure: () -> Bool
    private let findHolder: () -> String?
    private var sawSecure = false
    private var holder: String?
    private var menuOpen = false

    init(trusted: @escaping () -> Bool, secure: @escaping () -> Bool, holder: @escaping () -> String?) {
        self.trusted = trusted
        self.secure = secure
        findHolder = holder
        refresh()
    }

    func refresh() {
        // Terminal's Secure Keyboard Entry lets go while Rustkey's menu has focus, so a reading
        // then would drop the `!` and the holder the open menu names.
        guard !menuOpen else {
            return
        }
        sawSecure = secure()
        holder = sawSecure ? findHolder() : nil
        let now = TypingBlock.current(trusted: trusted(), secure: sawSecure)
        if now != block {
            block = now
        }
    }

    func menuOpened() {
        menuOpen = true
    }

    func menuClosed() {
        menuOpen = false
        refresh()
    }

    // Opening Rustkey's menu takes focus from the app, and Terminal's Secure Keyboard Entry
    // lets go while it isn't focused: the menu explains what the last refresh saw.
    func secureNotice() -> SecureInputNotice? {
        if secure() {
            return SecureInputNotice.forSecureInput(true, holder: findHolder())
        }
        return SecureInputNotice.forSecureInput(sawSecure, holder: holder)
    }
}
