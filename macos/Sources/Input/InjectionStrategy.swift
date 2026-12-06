enum InjectionStrategy: Equatable {
    case normal
    case perCharacter
    case selectThenRetype
    case slowPerCharacter

    // Per-event pacing for apps that drop rapid input.
    var delayMilliseconds: Int {
        switch self {
        case .perCharacter:
            return 5
        case .slowPerCharacter:
            return 20
        case .normal, .selectThenRetype:
            return 0
        }
    }

    // Maps the frontmost app's bundle ID to how it accepts synthetic text.
    static func forBundleID(_ bundleID: String?) -> InjectionStrategy {
        guard let id = bundleID?.lowercased(), !id.isEmpty else {
            return .normal
        }
        if id.hasPrefix("com.adobe.") {
            return .slowPerCharacter
        }
        switch id {
        case "com.google.chrome", "com.coccoc.coccoc", "com.microsoft.edgemac", "com.apple.campo", "com.apple.spotlight":
            return .selectThenRetype
        case "com.apple.terminal", "com.todesktop.230313mzl4w4u92":
            return .perCharacter
        default:
            return .normal
        }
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
        case .normal, .selectThenRetype:
            return strategy
        }
    }
}
