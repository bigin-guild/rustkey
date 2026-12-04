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
        message: "Turn on Rustkey in System Settings → Privacy & Security → Accessibility, then open Rustkey again.",
        settingsURL: accessibilityPane
    )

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
