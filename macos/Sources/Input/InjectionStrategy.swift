enum InjectionStrategy: Equatable {
    case normal
    case perCharacter
    case selectThenRetype
    case selectChangedTail
    case slowPerCharacter
    /// WebKit handles a text event posted right after a Backspace first; one wait keeps the order.
    case pauseBeforeText

    // Per-event pacing for apps that drop rapid input.
    var delayMilliseconds: Int {
        switch self {
        case .perCharacter:
            return 5
        case .slowPerCharacter:
            return 20
        case .pauseBeforeText:
            return 15
        case .normal, .selectThenRetype, .selectChangedTail:
            return 0
        }
    }

    /// Spotlight's panel, by lowercased bundle ID.
    static let spotlight: Set<String> = ["com.apple.campo", "com.apple.spotlight"]

    // Maps the frontmost app's bundle ID to how it accepts synthetic text.
    static func forBundleID(_ bundleID: String?, webKit: Bool = false) -> InjectionStrategy {
        guard let id = bundleID?.lowercased(), !id.isEmpty else {
            return webKit ? .pauseBeforeText : .normal
        }
        if id.hasPrefix("com.adobe.") {
            return .slowPerCharacter
        }
        switch id {
        case "com.google.chrome", "com.coccoc.coccoc", "com.microsoft.edgemac":
            return .selectChangedTail
        case _ where spotlight.contains(id):
            return .selectThenRetype
        case "com.apple.terminal", "com.todesktop.230313mzl4w4u92":
            return .perCharacter
        default:
            return webKit ? .pauseBeforeText : .normal
        }
    }

    // Retyping only what changed keeps the caret moving forward; Spotlight's
    // path selects the whole word, so it retypes all of it.
    static func edit(
        _ strategy: InjectionStrategy,
        backspaces: Int,
        text: String,
        kept: Int
    ) -> (backspaces: Int, text: String) {
        guard strategy != .selectThenRetype, kept > 0 else {
            return (backspaces, text)
        }
        // The engine counts Unicode scalars; the cut moves back to the start of
        // the character it falls in, so a decomposed accent stays with its letter.
        var whole = 0
        for character in text {
            let scalars = character.unicodeScalars.count
            guard whole + scalars <= kept else {
                break
            }
            whole += scalars
        }
        let tail = String(String.UnicodeScalarView(text.unicodeScalars.dropFirst(whole)))
        return (backspaces - whole, tail)
    }

    // A long replacement would pace past what the tap tolerates, so it falls
    // back to the fast path instead of freezing input (prd.md §8.2).
    static func effective(
        _ strategy: InjectionStrategy,
        backspaces: Int,
        characters: Int
    ) -> InjectionStrategy {
        switch strategy {
        case .perCharacter, .slowPerCharacter:
            let events = max(0, backspaces) + max(0, characters)
            return events * strategy.delayMilliseconds > 100 ? .normal : strategy
        case .normal, .selectThenRetype, .selectChangedTail, .pauseBeforeText:
            return strategy
        }
    }
}
