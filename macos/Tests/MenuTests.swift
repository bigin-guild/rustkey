import Foundation

@main
struct MenuTests {
    static func main() {
        var failures = 0
        failures += statusTitleFailures()
        failures += secureNoticeFailures()
        failures += secureHolderFailures()
        failures += inputMethodNoticeFailures()
        failures += persistenceFailures()
        failures += permissionNoticeFailures()
        failures += inputMethodMenuFailures()
        if failures > 0 {
            exit(1)
        }
        print("menu tests: all cases pass")
    }

    static func freshDefaults() -> UserDefaults {
        let name = "dev.rustkey.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    static func statusTitleFailures() -> Int {
        vietkey_init(0)
        let state = AppState(defaults: freshDefaults())
        var failures = 0
        if AppState.statusTitle(for: state.mode) != "VI" {
            print("FAIL default title: \(AppState.statusTitle(for: state.mode))")
            failures += 1
        }
        if AppState.statusAccessibilityLabel(for: state.mode) != "Rustkey: Vietnamese" {
            print("FAIL default label: \(AppState.statusAccessibilityLabel(for: state.mode))")
            failures += 1
        }
        state.setMode(.english)
        if AppState.statusTitle(for: state.mode) != "EN" {
            print("FAIL English title: \(AppState.statusTitle(for: state.mode))")
            failures += 1
        }
        if AppState.statusAccessibilityLabel(for: state.mode) != "Rustkey: English" {
            print("FAIL English label: \(AppState.statusAccessibilityLabel(for: state.mode))")
            failures += 1
        }
        if AppState.statusTitle(for: .vietnamese) != "VI"
            || AppState.statusTitle(for: .english) != "EN" {
            print("FAIL static status titles")
            failures += 1
        }
        if AppState.statusAccessibilityLabel(for: .vietnamese) != "Rustkey: Vietnamese" {
            print("FAIL static Vietnamese label")
            failures += 1
        }
        return failures
    }

    static func secureNoticeFailures() -> Int {
        var failures = 0
        if SecureInputNotice.forSecureInput(false) != nil {
            print("FAIL a notice was offered while Secure Input is off")
            failures += 1
        }
        guard let notice = SecureInputNotice.forSecureInput(true) else {
            print("FAIL no notice while Secure Input is on")
            return failures + 1
        }
        if notice.title != "Secure Input is on" {
            print("FAIL notice title: \(notice.title)")
            failures += 1
        }
        if notice.hint.isEmpty {
            print("FAIL the notice has no hint")
            failures += 1
        }
        return failures
    }

    // AC-001 to AC-003
    static func secureHolderFailures() -> Int {
        var failures = 0
        func expect(_ notice: SecureInputNotice?, _ title: String, _ hint: String, _ name: String) {
            if notice?.title != title || notice?.hint != hint {
                print("FAIL \(name): \(notice?.title ?? "nil") / \(notice?.hint ?? "nil")")
                failures += 1
            }
        }
        expect(
            SecureInputNotice.forSecureInput(true, holder: "iTerm2"),
            "Secure Input is on in iTerm2",
            "Keys pass through. Turn it off in iTerm2, or quit iTerm2.",
            "a named holder"
        )
        expect(
            SecureInputNotice.forSecureInput(true, holder: "loginwindow"),
            "Secure Input is stuck on",
            "Keys pass through. Lock your Mac, then unlock it.",
            "the login window"
        )
        expect(
            SecureInputNotice.forSecureInput(true, holder: nil),
            "Secure Input is on",
            "Keys pass through. Turn it off in the app that enabled it.",
            "an unknown holder"
        )
        if SecureInputNotice.forSecureInput(false, holder: "iTerm2") != nil {
            print("FAIL a notice was offered while Secure Input is off, with a holder")
            failures += 1
        }
        return failures
    }

    static func inputMethodNoticeFailures() -> Int {
        var failures = 0
        if InputMethodNotice.forInputMethod(nil) != nil {
            print("FAIL a notice was offered with no input method active")
            failures += 1
        }
        guard let notice = InputMethodNotice.forInputMethod("Pinyin – Simplified") else {
            print("FAIL no notice while an input method is active")
            return failures + 1
        }
        if notice.title != "Pinyin – Simplified is active" {
            print("FAIL input method notice title: \(notice.title)")
            failures += 1
        }
        if notice.hint != "Keys pass through. Switch to ABC to type Vietnamese." {
            print("FAIL input method notice hint: \(notice.hint)")
            failures += 1
        }
        return failures
    }

    // The menu lists Telex and VNI with the current one checked, and choosing one
    // switches the method as Settings does: saved, and typed with at once.
    static func inputMethodMenuFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        func expect(_ condition: Bool, _ message: String) {
            if !condition {
                print("FAIL \(message)")
                failures += 1
            }
        }
        let defaults = freshDefaults()
        let state = AppState(defaults: defaults)
        expect(InputMethodMenu.entries.map(\.title) == ["Telex", "VNI"], "the menu lists \(InputMethodMenu.entries.map(\.title))")
        expect(InputMethodMenu.isChecked(.telex, in: state) && !InputMethodMenu.isChecked(.vni, in: state), "Telex is not the only checked method on a new install")

        InputMethodMenu.choose(.vni, in: state)
        expect(state.inputMethod == .vni, "choosing VNI left \(state.inputMethod)")
        expect(InputMethodMenu.isChecked(.vni, in: state) && !InputMethodMenu.isChecked(.telex, in: state), "VNI is not the only checked method after choosing it")
        expect(defaults.string(forKey: "rustkey.inputMethod") == "vni", "choosing VNI was not saved")
        var last: vietkey_result?
        for keycode in [UInt16(0), 18] { // a1
            last = vietkey_process_key(keycode, 0, 0)
        }
        expect(last?.text.map { String(cString: $0) } == "á", "a1 does not type á after choosing VNI")
        _ = vietkey_process_key(49, 0, 0)

        InputMethodMenu.choose(.telex, in: state)
        expect(state.inputMethod == .telex && defaults.string(forKey: "rustkey.inputMethod") == "telex", "choosing Telex back was not applied")
        return failures
    }

    static func persistenceFailures() -> Int {
        vietkey_init(0)
        let defaults = freshDefaults()
        let first = AppState(defaults: defaults)
        first.setMode(.english)
        first.setToneStyle(.new)
        // A clean engine: only the persisted values can make `second` English/new.
        vietkey_init(0)
        let second = AppState(defaults: defaults)
        var failures = 0
        if second.mode != .english {
            print("FAIL mode did not persist: \(second.mode)")
            failures += 1
        }
        if second.toneStyle != .new {
            print("FAIL tone style did not persist: \(second.toneStyle)")
            failures += 1
        }

        // English mode reached the engine: every key passes through.
        for keycode in [UInt16(9), 34, 14, 14, 38, 17] {
            let result = vietkey_process_key(keycode, 0, 0)
            if result.action != VIETKEY_PASS_THROUGH {
                print("FAIL English mode transformed a key")
                failures += 1
                break
            }
        }

        // The new tone style reached the engine: `hoaf` renders with it.
        second.setMode(.vietnamese)
        var last: vietkey_result?
        for keycode in [UInt16(4), 31, 0, 3] {
            last = vietkey_process_key(keycode, 0, 0)
        }
        if let text = last?.text, String(cString: text) == "hoà" {
            // The rendering carries the new tone placement.
        } else {
            print("FAIL the new tone style did not reach the engine")
            failures += 1
        }

        // Corrupt values fall back to Vietnamese and the old style.
        second.setToneStyle(.new)
        let corrupt = freshDefaults()
        corrupt.set("bogus", forKey: "rustkey.inputMode")
        corrupt.set("bogus", forKey: "rustkey.toneStyle")
        let fallback = AppState(defaults: corrupt)
        if fallback.mode != .vietnamese {
            print("FAIL corrupt mode did not fall back: \(fallback.mode)")
            failures += 1
        }
        if fallback.toneStyle != .old {
            print("FAIL corrupt tone style did not fall back: \(fallback.toneStyle)")
            failures += 1
        }

        // The fallback reached the engine: `hoaf` renders in the old style.
        var lastFallback: vietkey_result?
        for keycode in [UInt16(4), 31, 0, 3] {
            lastFallback = vietkey_process_key(keycode, 0, 0)
        }
        if let text = lastFallback?.text, String(cString: text) == "hòa" {
            // The fallback style is the one in effect.
        } else {
            print("FAIL the corrupt fallback did not reach the engine")
            failures += 1
        }
        return failures
    }

    static func permissionNoticeFailures() -> Int {
        var failures = 0
        let pane = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"

        let missing = PermissionNotice.accessibilityMissing
        if missing.title != "Rustkey needs Accessibility access" {
            print("FAIL missing-permission title: \(missing.title)")
            failures += 1
        }
        if !missing.message.contains("Privacy & Security → Accessibility")
            || !missing.message.contains("Typing starts")
            || missing.message.contains("open Rustkey again") {
            print("FAIL missing-permission message: \(missing.message)")
            failures += 1
        }
        if missing.settingsURL.absoluteString != pane {
            print("FAIL missing-permission URL: \(missing.settingsURL)")
            failures += 1
        }

        if PermissionNotice.forTrust(false) != missing {
            print("FAIL an untrusted menu shows no notice")
            failures += 1
        }
        if PermissionNotice.forTrust(true) != nil {
            print("FAIL a trusted menu shows a notice")
            failures += 1
        }
        if PermissionNotice.openSettingsTitle != "Open Accessibility Settings…" {
            print("FAIL open-settings title: \(PermissionNotice.openSettingsTitle)")
            failures += 1
        }
        // NSMenu items never wrap: a long line widens the whole menu.
        let hints = PermissionNotice.menuHints
        if hints.count != 2
            || !hints[0].contains("Privacy & Security → Accessibility")
            || !hints[1].contains("Typing starts")
            || hints.contains(where: { $0.count > 60 }) {
            print("FAIL menu hints: \(hints)")
            failures += 1
        }

        let failed = PermissionNotice.tapFailed
        if failed.title != "Rustkey could not start" {
            print("FAIL tap-failure title: \(failed.title)")
            failures += 1
        }
        if !failed.message.contains("Accessibility") {
            print("FAIL tap-failure message: \(failed.message)")
            failures += 1
        }
        if failed.settingsURL.absoluteString != pane {
            print("FAIL tap-failure URL: \(failed.settingsURL)")
            failures += 1
        }
        return failures
    }
}
