import Foundation

// Run beside `vi.lproj` and `en.lproj`, with `vi` or `en` as the expected
// language and `-AppleLanguages` choosing the Mac's language.
@main
struct LocalizationTests {
    static var failures = 0

    static func expect(_ actual: String?, _ expected: String) {
        if actual != expected {
            print("FAIL expected \"\(expected)\", got \"\(actual ?? "nil")\"")
            failures += 1
        }
    }

    static func main() {
        switch CommandLine.arguments.dropFirst().first {
        case "vi": vietnameseCopy()
        case "en": englishCopy()
        default:
            print("usage: localization-tests vi|en -AppleLanguages '(<language>)'")
            exit(2)
        }
        if failures > 0 {
            exit(1)
        }
        print("localization tests: all cases pass")
    }

    static func vietnameseCopy() {
        expect(SettingsTab.general.title, "Chung")
        expect(SettingsTab.typing.title, "Gõ phím")
        expect(SettingsTab.shortcuts.title, "Phím tắt")
        expect(SettingsTab.text.title, "Văn bản")
        expect(SettingsTab.about.title, "Giới thiệu")
        expect(TypingCopy.example(for: .telex), "aa → â, s → á")
        expect(TypingCopy.example(for: .vni), "a6 → â, a1 → á")
        expect(TypingCopy.quickTelexExample, "cc → ch, gg → gi, …")
        expect(TypingCopy.quickConsonantsExample, "f → ph, j → gi, w → qu, …")
        expect(TypingCopy.telexOnly, "Chỉ dùng với Telex")
        expect(NSLocalizedString("Method", comment: ""), "Cách gõ")
        expect(NSLocalizedString("Input method", comment: ""), "Kiểu gõ")
        expect(TypingCopy.quickTelexHelp, "cc → ch, gg → gi, kk → kh, nn → ng, pp → ph, qq → qu, tt → th. Chỉ dùng với Telex.")
        expect(TypingCopy.quickConsonantsHelp, "Đầu từ f → ph, j → gi, w → qu; cuối từ g → ng, h → nh, k → ch. Chỉ dùng với Telex.")
        expect(RememberedAppsCopy.summary(count: 0), "Chưa có")
        expect(RememberedAppsCopy.summary(count: 1), "1 ứng dụng")
        expect(RememberedAppsCopy.summary(count: 3), "3 ứng dụng")
        expect(LearnedWordsCopy.summary(count: 0), "Chưa có")
        expect(LearnedWordsCopy.summary(count: 1), "1 từ")
        expect(LearnedWordsCopy.summary(count: 12), "12 từ")
        expect(LearnedWordsCopy.caption, "Nút “Thêm” giữ nguyên các phím đã gõ, ví dụ rows. Nút “Giữ dạng” giữ nguyên chữ có dấu, ví dụ ể.")
        expect(LearnedWordsCopy.notOneWord, "Từ đã học là một từ, không có dấu cách.")
        expect(LearnedWordsCopy.refusal(for: "rồi"), "Nút “Thêm” chỉ nhận phím không dấu, ví dụ rows; dùng nút “Giữ dạng” để giữ chữ có dấu.")
        expect(LearnedWordsCopy.keepShownRefusal(for: "eer abc", shown: nil), "Từ đã học là một từ, không có dấu cách.")
        expect(LearnedWordsCopy.keepShownRefusal(for: "abc", shown: nil), "Các phím này không tạo dấu; nút Thêm giữ nguyên chúng.")
        expect(LearnedWordsCopy.keepShownRefusal(for: "eer", shown: "ể"), "Rustkey không lưu được danh sách từ đã học. Danh sách vẫn như cũ.")
        expect(LearnedWordsCopy.keepShown("ể"), "Giữ dạng ể")
        expect(LearnedWordsCopy.keepShown(nil), "Giữ dạng hiện ra")
        expect(LearnedWordsCopy.noMarks, "Các phím này không tạo dấu; nút Thêm giữ nguyên chúng.")
        expect(LearnedWordsCopy.refusal(for: "hai từ"), "Từ đã học là một từ, không có dấu cách.")
        expect(LearnedWordsCopy.escapeToggle, "Esc trả từ về phím đã gõ")
        expect(LearnedWordsCopy.escapeFooter(escapeRestores: true), "Nhấn Esc ngay sau một từ để trả về các phím đã gõ. Trả về cùng một từ hai lần sẽ thêm vào Từ đã học.")
        expect(LearnedWordsCopy.escapeFooter(escapeRestores: false), "Esc kết thúc từ và đến ứng dụng như bình thường. Không phím nào được trả về và không từ nào được học.")
        expect(
            LoginItemCopy.footer(status: .enabled, failure: nil, installed: true),
            "Mở Rustkey khi bạn đăng nhập để gõ tiếng Việt được ngay."
        )
        expect(
            LoginItemCopy.footer(status: .off, failure: nil, installed: false),
            "Chuyển Rustkey vào thư mục Ứng dụng để mở khi đăng nhập."
        )
        expect(AboutInfo.summary, "Bộ gõ tiếng Việt Telex và VNI cho macOS")
        expect(AboutInfo.versionLine(["CFBundleShortVersionString": "1.0", "CFBundleVersion": "3"]), "Phiên bản 1.0 (3)")
        expect(UpdateStatus.checking.message, "Đang kiểm tra…")
        expect(UpdateStatus.upToDate("1.0").message, "Rustkey 1.0 là phiên bản mới nhất.")
        expect(UpdateStatus.available("1.1").downloadLabel, "Tải về Rustkey 1.1")
        expect(PermissionNotice.accessibilityMissing.title, "Rustkey cần quyền Trợ năng")
        expect(PermissionNotice.openSettingsTitle, "Mở cài đặt Trợ năng…")
        expect(SecureInputNotice.forSecureInput(true)?.title, "Nhập liệu bảo mật đang bật")
        expect(SecureInputNotice.forSecureInput(true, holder: "iTerm2")?.title, "Nhập liệu bảo mật đang bật trong iTerm2")
        expect(
            SecureInputNotice.forSecureInput(true, holder: "iTerm2")?.hint,
            "Rustkey tạm không gõ dấu. Hãy tắt Nhập liệu bảo mật trong iTerm2 hoặc thoát iTerm2."
        )
        expect(SecureInputNotice.forSecureInput(true, holder: "loginwindow")?.title, "Nhập liệu bảo mật bị kẹt")
        expect(
            SecureInputNotice.forSecureInput(true, holder: "loginwindow")?.hint,
            "Rustkey tạm không gõ dấu. Hãy khóa máy rồi mở khóa lại."
        )
        expect(TypingBlock.secureInput.accessibilityLabel, "Rustkey: Nhập liệu bảo mật đang bật")
        expect(TypingBlock.accessibility.accessibilityLabel, "Rustkey: cần quyền Trợ năng")
        expect(UpdateStatus.dailyToggle, "Tự động kiểm tra cập nhật mỗi ngày")
        expect(SettingsBackupCopy.section, "Sao lưu")
        expect(SettingsBackupCopy.row, "Tệp cài đặt")
        expect(SettingsBackupCopy.backUp, "Sao lưu…")
        expect(SettingsBackupCopy.restore, "Khôi phục…")
        expect(SettingsBackupCopy.footer, "Gồm cài đặt, gõ tắt, từ đã học và ứng dụng đã nhớ của bạn.")
        expect(SettingsBackupCopy.confirmTitle, "Khôi phục cài đặt từ bản sao lưu này?")
        expect(SettingsBackupCopy.confirmMessage, "Cài đặt, gõ tắt, từ đã học và ứng dụng đã nhớ hiện có sẽ được thay bằng bản sao lưu.")
        expect(SettingsBackupCopy.confirmButton, "Khôi phục")
        expect(SettingsBackupProblem.notABackup.title, "Tệp này không phải bản sao lưu của Rustkey")
        expect(SettingsBackupProblem.notABackup.message, "Chưa có gì thay đổi.")
        expect(SettingsBackupProblem.unreadable.title, "Rustkey không đọc được tệp này")
        expect(SettingsBackupProblem.newerVersion.title, "Bản sao lưu này được tạo bằng phiên bản Rustkey mới hơn")
        expect(SettingsBackupProblem.newerVersion.message, "Hãy cập nhật Rustkey rồi khôi phục lại. Chưa có gì thay đổi.")
        expect(SettingsBackupProblem.notSaved.title, "Chưa khôi phục được hết bản sao lưu")
        expect(SettingsBackupProblem.notSaved.message, "Rustkey không lưu được gõ tắt hoặc từ đã học. Hãy thử lại.")
        expect(SettingsBackupProblem.saveFailed.title, "Rustkey không lưu được bản sao lưu")
        expect(SettingsBackupProblem.saveFailed.message, "Hãy chọn thư mục khác rồi thử lại.")
        expect(InputMethodNotice.forInputMethod("Pinyin – Simplified")?.title, "Đang dùng Pinyin – Simplified")
        expect(
            InputMethodNotice.forInputMethod("Pinyin – Simplified")?.hint,
            "Rustkey tạm không gõ dấu. Hãy chuyển sang ABC để gõ tiếng Việt."
        )
        expect(
            ShortcutHint.title(for: ShortcutSettings(custom: true, globe: true)),
            "Nhấn Option+Z hoặc phím Globe (fn) để chuyển ngôn ngữ"
        )
        expect(AppState.statusAccessibilityLabel(for: .vietnamese), "Rustkey: Tiếng Việt")
        expect(AppState.statusAccessibilityLabel(for: .english), "Rustkey: Tiếng Anh")
        expect(InterfaceLanguage.system.title, "Theo macOS")
        expect(AbbreviationsCopy.summary(count: 1), "1 từ tắt")
        expect(AbbreviationsCopy.summary(count: 16), "16 từ tắt")
        expect(AbbreviationsCopy.footer(nil), "Từ tắt được thay khi kết thúc từ (vn → Việt Nam). Từ đã học chỉ lưu trên máy Mac này và không bao giờ được gửi đi.")
        expect(AbbreviationsCopy.footer(.invalidImport(line: 3)), "Từ tắt được thay khi kết thúc từ (vn → Việt Nam). Từ đã học chỉ lưu trên máy Mac này và không bao giờ được gửi đi.")
        expect(AbbreviationsCopy.message(.invalidImport(line: 3)), "Không đọc được dòng 3 của tệp đó. Chưa nhập mục nào.")
        expect(AbbreviationsCopy.footer(.notSavedUnreadable(line: 2)), "Rustkey không lưu được danh sách từ tắt, và không đọc được dòng 2 của abbreviations.tsv, nên vẫn đang dùng danh sách có sẵn.")
        expect(AbbreviationsCopy.message(.notSavedUnreadable(line: 0)), "Rustkey không lưu được danh sách từ tắt, và không đọc được abbreviations.tsv, nên vẫn đang dùng danh sách có sẵn.")
        expect(AbbreviationsCopy.message(.lineBreak), "Phần thay bằng chỉ có một dòng, không xuống dòng.")
        expect(AbbreviationsCopy.footer(.lineBreak), "Từ tắt được thay khi kết thúc từ (vn → Việt Nam). Từ đã học chỉ lưu trên máy Mac này và không bao giờ được gửi đi.")
        expect(InterfaceLanguage.vietnamese.title, "Tiếng Việt")
        expect(InterfaceLanguage.english.title, "English")
        expect(RestartCopy.footer, "Khởi động lại Rustkey để đổi ngôn ngữ.")
        expect(RestartCopy.button, "Khởi động lại ngay")
        expect(
            ShortcutHint.title(for: ShortcutSettings(custom: true, globe: false, shortcut: SwitchShortcut(keycode: nil, modifiers: [.control, .shift]))),
            "Nhấn Control+Shift để chuyển ngôn ngữ"
        )
        expect(ShortcutCopy.prompt(nil), "Nhấn tổ hợp phím…")
        expect(ShortcutCopy.prompt(.needsTwoModifiers), "Nhấn hai phím bổ trợ, như Control+Shift")
        expect(MenuBarCopy.showBadge, "Hiện biểu tượng ngôn ngữ trên thanh menu")
    }

    static func englishCopy() {
        expect(SettingsTab.general.title, "General")
        expect(SettingsTab.text.title, "Text")
        expect(TypingCopy.example(for: .telex), "aa → â, s → á")
        expect(TypingCopy.example(for: .vni), "a6 → â, a1 → á")
        expect(TypingCopy.quickTelexExample, "cc → ch, gg → gi, …")
        expect(TypingCopy.quickConsonantsExample, "f → ph, j → gi, w → qu, …")
        expect(TypingCopy.telexOnly, "Telex only")
        expect(TypingCopy.quickTelexHelp, "cc → ch, gg → gi, kk → kh, nn → ng, pp → ph, qq → qu, tt → th. Telex only.")
        expect(TypingCopy.quickConsonantsHelp, "At the start of a word f → ph, j → gi, w → qu; at the end g → ng, h → nh, k → ch. Telex only.")
        expect(RememberedAppsCopy.summary(count: 0), "None")
        expect(RememberedAppsCopy.summary(count: 1), "1 app")
        expect(RememberedAppsCopy.summary(count: 3), "3 apps")
        expect(LearnedWordsCopy.summary(count: 0), "None")
        expect(LearnedWordsCopy.summary(count: 1), "1 word")
        expect(LearnedWordsCopy.summary(count: 12), "12 words")
        expect(LearnedWordsCopy.caption, "“Add” keeps the keys you typed, like rows. “Keep as” keeps the word with its marks, like ể.")
        expect(LearnedWordsCopy.notOneWord, "A learned word is one word, with no spaces.")
        expect(LearnedWordsCopy.refusal(for: "rồi"), "“Add” takes keys without marks, like rows; use “Keep as” to keep a word with its marks.")
        expect(LearnedWordsCopy.keepShownRefusal(for: "eer abc", shown: nil), "A learned word is one word, with no spaces.")
        expect(LearnedWordsCopy.keepShownRefusal(for: "abc", shown: nil), "These keys show no marks; Add keeps them as typed.")
        expect(LearnedWordsCopy.keepShown("ể"), "Keep as ể")
        expect(LearnedWordsCopy.keepShown(nil), "Keep as shown")
        expect(LearnedWordsCopy.noMarks, "These keys show no marks; Add keeps them as typed.")
        expect(LearnedWordsCopy.refusal(for: "two words"), "A learned word is one word, with no spaces.")
        expect(LearnedWordsCopy.escapeToggle, "Escape gives back the typed keys")
        expect(LearnedWordsCopy.escapeFooter(escapeRestores: true), "Press Escape right after a word to get back the keys you typed. Rolling the same word back twice adds it to Learned words.")
        expect(LearnedWordsCopy.escapeFooter(escapeRestores: false), "Escape ends the word and reaches the app as usual. No keys are given back and no word is learned.")
        expect(AbbreviationsCopy.summary(count: 1), "1 entry")
        expect(AbbreviationsCopy.summary(count: 16), "16 entries")
        expect(AbbreviationsCopy.footer(nil), "Abbreviations expand when a word ends (vn → Việt Nam). Learned words stay on this Mac and are never sent.")
        expect(AbbreviationsCopy.footer(.unreadableFile(line: 2)), "Line 2 of abbreviations.tsv can't be read, so the built-in list is in use. Your next change keeps that file as abbreviations.tsv.bak.")
        expect(AbbreviationsCopy.footer(.notSavedUnreadable(line: 2)), "Rustkey couldn't save your abbreviations, and line 2 of abbreviations.tsv can't be read, so the built-in list is still in use.")
        expect(AbbreviationsCopy.message(.notSavedUnreadable(line: 0)), "Rustkey couldn't save your abbreviations, and can't read abbreviations.tsv, so the built-in list is still in use.")
        expect(AbbreviationsCopy.message(.lineBreak), "An expansion is one line, with no line breaks.")
        expect(InterfaceLanguage.vietnamese.title, "Tiếng Việt")
        expect(InterfaceLanguage.english.title, "English")
        expect(
            LoginItemCopy.footer(status: .enabled, failure: nil, installed: true),
            "Starts Rustkey when you log in, so Vietnamese typing is ready."
        )
        expect(AboutInfo.summary, "Vietnamese Telex and VNI input for macOS")
        expect(AboutInfo.versionLine(["CFBundleShortVersionString": "1.0", "CFBundleVersion": "3"]), "Version 1.0 (3)")
        expect(UpdateStatus.upToDate("1.0").message, "Rustkey 1.0 is the latest version.")
        expect(UpdateStatus.available("1.1").downloadLabel, "Download Rustkey 1.1")
        expect(PermissionNotice.accessibilityMissing.title, "Rustkey needs Accessibility access")
        expect(SecureInputNotice.forSecureInput(true)?.title, "Secure Input is on")
        expect(SecureInputNotice.forSecureInput(true, holder: "iTerm2")?.title, "Secure Input is on in iTerm2")
        expect(SecureInputNotice.forSecureInput(true, holder: "loginwindow")?.hint, "Keys pass through. Lock your Mac, then unlock it.")
        expect(TypingBlock.accessibility.accessibilityLabel, "Rustkey: needs Accessibility access")
        expect(UpdateStatus.dailyToggle, "Check for updates daily")
        expect(SettingsBackupCopy.section, "Backup")
        expect(SettingsBackupCopy.row, "Settings file")
        expect(SettingsBackupCopy.backUp, "Back Up…")
        expect(SettingsBackupCopy.restore, "Restore…")
        expect(SettingsBackupCopy.footer, "Holds your settings, abbreviations, learned words and remembered apps.")
        expect(SettingsBackupCopy.confirmTitle, "Restore settings from this backup?")
        expect(SettingsBackupCopy.confirmMessage, "Your current settings, abbreviations, learned words and remembered apps are replaced.")
        expect(SettingsBackupCopy.confirmButton, "Restore")
        expect(SettingsBackupProblem.notABackup.title, "This file isn't a Rustkey backup")
        expect(SettingsBackupProblem.notABackup.message, "Nothing was changed.")
        expect(SettingsBackupProblem.unreadable.title, "Rustkey couldn't read this file")
        expect(SettingsBackupProblem.newerVersion.title, "This backup is from a newer Rustkey")
        expect(SettingsBackupProblem.newerVersion.message, "Update Rustkey, then restore it. Nothing was changed.")
        expect(SettingsBackupProblem.notSaved.title, "Some of the backup wasn't restored")
        expect(SettingsBackupProblem.notSaved.message, "Rustkey couldn't save the abbreviations or learned words. Try again.")
        expect(SettingsBackupProblem.saveFailed.title, "Rustkey couldn't save the backup")
        expect(SettingsBackupProblem.saveFailed.message, "Choose another folder and try again.")
        expect(InputMethodNotice.forInputMethod("Pinyin – Simplified")?.title, "Pinyin – Simplified is active")
        expect(
            ShortcutHint.title(for: ShortcutSettings(custom: true, globe: true)),
            "Option+Z or Globe (fn) switches the language"
        )
        expect(AppState.statusAccessibilityLabel(for: .vietnamese), "Rustkey: Vietnamese")
        expect(MenuBarCopy.showBadge, "Show language badge in menu bar")
    }
}
