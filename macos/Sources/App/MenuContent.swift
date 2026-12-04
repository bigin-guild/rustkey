import Foundation

struct PermissionNotice: Equatable {
    let title: String
    let message: String
    let settingsURL: URL

    private static let accessibilityPane = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    )!

    static let accessibilityMissing = PermissionNotice(
        title: "Rustkey needs Accessibility access",
        message: "Turn on Rustkey in System Settings → Privacy & Security → Accessibility. Typing starts once it is on.",
        settingsURL: accessibilityPane
    )

    static let openSettingsTitle = "Open Accessibility Settings…"

    // NSMenu items never wrap, so the alert-length message is split for the menu.
    static let menuHints = [
        "Turn on Rustkey in Privacy & Security → Accessibility.",
        "Typing starts once it is on.",
    ]

    static func forTrust(_ trusted: Bool) -> PermissionNotice? {
        trusted ? nil : accessibilityMissing
    }

    static let tapFailed = PermissionNotice(
        title: "Rustkey could not start",
        message: "macOS did not let Rustkey read the keyboard. Check that Rustkey is turned on in System Settings → Privacy & Security → Accessibility, then open Rustkey again.",
        settingsURL: accessibilityPane
    )
}

struct SecureInputNotice: Equatable {
    let title: String
    let hint: String

    static func forSecureInput(_ enabled: Bool) -> SecureInputNotice? {
        guard enabled else {
            return nil
        }
        return SecureInputNotice(
            title: "Secure Input is on",
            hint: "Keys pass through. Turn it off in the app that enabled it."
        )
    }
}

enum ShortcutHint {
    static func title(for shortcuts: ShortcutSettings) -> String? {
        switch (shortcuts.optionZ, shortcuts.globe) {
        case (true, true):
            return "Option+Z or Globe (fn) switches the language"
        case (true, false):
            return "Option+Z switches the language"
        case (false, true):
            return "Globe (fn) switches the language"
        case (false, false):
            return nil
        }
    }

    static let globeNote = "For Globe to only switch the language, set System Settings → Keyboard → \"Press 🌐 key to\" to Do Nothing."
}
