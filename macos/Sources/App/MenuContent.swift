import Foundation

struct PermissionNotice: Equatable {
    let title: String
    let message: String
    let settingsURL: URL

    private static let accessibilityPane = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    )!

    static let accessibilityMissing = PermissionNotice(
        title: NSLocalizedString("Rustkey needs Accessibility access", comment: ""),
        message: NSLocalizedString("Turn on Rustkey in System Settings → Privacy & Security → Accessibility. Typing starts once it is on.", comment: ""),
        settingsURL: accessibilityPane
    )

    static let openSettingsTitle = NSLocalizedString("Open Accessibility Settings…", comment: "Menu item")

    // NSMenu items never wrap, so the alert-length message is split for the menu.
    static let menuHints = [
        NSLocalizedString("Turn on Rustkey in Privacy & Security → Accessibility.", comment: "Menu line"),
        NSLocalizedString("Typing starts once it is on.", comment: "Menu line"),
    ]

    static func forTrust(_ trusted: Bool) -> PermissionNotice? {
        trusted ? nil : accessibilityMissing
    }

    static let tapFailed = PermissionNotice(
        title: NSLocalizedString("Rustkey could not start", comment: ""),
        message: NSLocalizedString("macOS did not let Rustkey read the keyboard. Check that Rustkey is turned on in System Settings → Privacy & Security → Accessibility, then open Rustkey again.", comment: ""),
        settingsURL: accessibilityPane
    )
}

struct SecureInputNotice: Equatable {
    let title: String
    let hint: String

    /// `holder` is the name of the app holding Secure Input, `loginwindow` for the login window, nil when unknown.
    static func forSecureInput(_ enabled: Bool, holder: String? = nil) -> SecureInputNotice? {
        guard enabled else {
            return nil
        }
        switch holder {
        case nil:
            return SecureInputNotice(
                title: NSLocalizedString("Secure Input is on", comment: ""),
                hint: NSLocalizedString("Keys pass through. Turn it off in the app that enabled it.", comment: "")
            )
        case "loginwindow":
            return SecureInputNotice(
                title: NSLocalizedString("Secure Input is stuck on", comment: "Menu item; the login window holds it"),
                hint: NSLocalizedString("Keys pass through. Lock your Mac, then unlock it.", comment: "Menu line")
            )
        case let name?:
            return SecureInputNotice(
                title: String(format: NSLocalizedString("Secure Input is on in %@", comment: "Menu item; %@ is an app"), name),
                hint: String(
                    format: NSLocalizedString("Keys pass through. Turn it off in %1$@, or quit %1$@.", comment: "Menu line; %1$@ is an app"),
                    name
                )
            )
        }
    }
}

/// Why Rustkey can't type at all, shown on the menu bar item.
enum TypingBlock: Equatable {
    case accessibility
    case secureInput

    // The permission comes first: without it nothing works, whatever Secure Input does.
    static func current(trusted: Bool, secure: Bool) -> TypingBlock? {
        if !trusted {
            return .accessibility
        }
        return secure ? .secureInput : nil
    }

    var accessibilityLabel: String {
        switch self {
        case .accessibility:
            return NSLocalizedString("Rustkey: needs Accessibility access", comment: "Menu-bar item, spoken")
        case .secureInput:
            return NSLocalizedString("Rustkey: Secure Input is on", comment: "Menu-bar item, spoken")
        }
    }
}

struct InputMethodNotice: Equatable {
    let title: String
    let hint: String

    /// `name` is the active Chinese, Japanese or Korean input method's, nil when there is none.
    static func forInputMethod(_ name: String?) -> InputMethodNotice? {
        guard let name else {
            return nil
        }
        return InputMethodNotice(
            title: String(format: NSLocalizedString("%@ is active", comment: "Menu item; %@ is an input method such as Pinyin – Simplified"), name),
            hint: NSLocalizedString("Keys pass through. Switch to ABC to type Vietnamese.", comment: "Menu line")
        )
    }
}

/// The menu's input method items, under the language items.
enum InputMethodMenu {
    // Method names, the same in every language; Settings shows them with examples.
    static let entries: [(method: InputMethod, title: String)] = [(.telex, "Telex"), (.vni, "VNI")]

    static func isChecked(_ method: InputMethod, in state: AppState) -> Bool {
        state.inputMethod == method
    }

    static func choose(_ method: InputMethod, in state: AppState) {
        state.setInputMethod(method)
    }
}

enum ShortcutHint {
    /// `key` gives the character the current layout prints on a keycode.
    static func title(for shortcuts: ShortcutSettings, key: (UInt16) -> String? = SwitchShortcut.usKey) -> String? {
        let name = shortcuts.shortcut.name(key: key)
        switch (shortcuts.custom, shortcuts.globe) {
        case (true, true):
            return String(format: NSLocalizedString("%@ or Globe (fn) switches the language", comment: "Menu line; %@ is a shortcut such as Option+Z"), name)
        case (true, false):
            return String(format: NSLocalizedString("%@ switches the language", comment: "Menu line; %@ is a shortcut such as Option+Z"), name)
        case (false, true):
            return NSLocalizedString("Globe (fn) switches the language", comment: "Menu line")
        case (false, false):
            return nil
        }
    }

    static let globeNote = NSLocalizedString("For Globe to only switch the language, set System Settings → Keyboard → \"Press 🌐 key to\" to Do Nothing.", comment: "")
}
