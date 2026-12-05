# Vietnamese UI

## Why

**Request (verbatim):** "also check other vedicts to check which features functions should we included in this first version too." The user chose "Vietnamese UI" for the first version.

Rustkey is for people who type Vietnamese, yet its menu, Settings and alerts are only in English. A Mac set to Vietnamese should show Rustkey in Vietnamese too, as macOS's own apps do. This covers the menu bar and Settings of prd.md § 7.4, and the Secure Input and Accessibility notices of § 8.1 and § 8.3.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The interface language follows macOS: Vietnamese when Vietnamese comes first in System Settings → General → Language & Region, either for the whole Mac or for Rustkey alone under Applications; English otherwise | A language picker in Settings | macOS already has a per-app language setting; a second switch would disagree with it |
| Strings live in `macos/Resources/vi.lproj/Localizable.strings`, keyed by the English text. An empty `en.lproj` makes English the answer for every other language. `Info.plist` lists `CFBundleLocalizations` en and vi, and `build.sh` copies both folders | `.xcstrings` catalogs; a Swift dictionary of translations | The Command Line Tools build has no Xcode to compile catalogs; `.strings` files are read by Foundation at runtime |
| SwiftUI literals (`Text("…")`, `Toggle("…")`) are looked up automatically. Copy built in code (footers, menu items, alerts, update messages, counts) goes through `NSLocalizedString`, and counts use `String(format:)` with `%lld` | A helper function or a new strings file per pane | `NSLocalizedString` needs no new file in the many `swiftc` lists the tests compile |
| Untranslated: the name Rustkey, Telex, VNI, the VI and EN marks, key names (Option+Z, Globe (fn)), URLs and the GitHub address. They appear with `Text(verbatim:)` or as plain strings | Translating key names | They are names printed on keys and in macOS |
| Vietnamese copy is short and plain, uses macOS's own Vietnamese terms (Cài đặt hệ thống, Quyền riêng tư & Bảo mật, Trợ năng, Mục đăng nhập) and keeps each pane within the window without scrolling | Literal translation | Users meet the same words in System Settings |

## Acceptance criteria

- **AC-001** Given macOS prefers Vietnamese, when Rustkey shows its copy, then the Settings tab titles, the remembered-apps count, the Open at login footers, the About lines, the update messages, the Accessibility and Secure Input notices, the shortcut hint and the menu-bar item's spoken label are in Vietnamese.
- **AC-002** Given macOS prefers English or a language Rustkey has no translation for (French), when Rustkey shows the same copy, then it is in English as before.
- **AC-003** Given the Swift sources, then every user-visible string (SwiftUI literal or `NSLocalizedString` key) has a Vietnamese entry, the Vietnamese table has no entry the sources don't use, and the table parses.
- **AC-004** Given the built app, then `Contents/Resources` holds `en.lproj` and `vi.lproj`, and `Info.plist` lists en and vi in `CFBundleLocalizations`, so macOS's per-app language setting offers Vietnamese.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/LocalizationTests.swift › vietnameseCopy | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && mkdir -p rust/target/l10n/vi.lproj rust/target/l10n/en.lproj && cp macos/Resources/vi.lproj/Localizable.strings rust/target/l10n/vi.lproj/ && cp macos/Resources/en.lproj/Localizable.strings rust/target/l10n/en.lproj/ && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/LocalizationTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/l10n/localization-tests && rust/target/l10n/localization-tests vi -AppleLanguages '(vi)'` |
| AC-002 | macos/Tests/LocalizationTests.swift › englishCopy | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && mkdir -p rust/target/l10n/vi.lproj rust/target/l10n/en.lproj && cp macos/Resources/vi.lproj/Localizable.strings rust/target/l10n/vi.lproj/ && cp macos/Resources/en.lproj/Localizable.strings rust/target/l10n/en.lproj/ && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/LocalizationTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/l10n/localization-tests && rust/target/l10n/localization-tests en -AppleLanguages '(en)' && rust/target/l10n/localization-tests en -AppleLanguages '(fr)'` |
| AC-003 | scripts/test-localization.sh › coverage | `sh scripts/test-localization.sh coverage` |
| AC-004 | scripts/test-localization.sh › bundle | `sh scripts/test-localization.sh bundle` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README "Menu bar and Settings" (how to get the Vietnamese interface), design-system "Language" section with the glossary, CHANGELOG; no privacy claim changed
- [x] The change's record links the PRD section it implements — prd.md § 7.4 (menu bar and Settings), § 8.1 and § 8.3 (Secure Input and Accessibility notices), in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — every Settings pane and the remembered-apps sheet rendered off-screen with `-AppleLanguages (vi)` and checked for fit; the menu and alerts are checked by LocalizationTests, not clicked

## Review

- **Recommended and chosen:** UI (the diff touches `macos/Sources`); chosen by the trigger list, not asked (low risk). Code and security did not fire (no public surface).
- **Verdicts:** UI → `.sdlc/.work/findings/2026-12-05-m-vietnamese-ui/ui-reviewer-r1.md` PASS (wording rated a fix), `ui-reviewer-r2.md` PASS
- **Fixed:** "Ghi công" for Acknowledgments; a Secure Input hint that names Nhập liệu bảo mật; "Nút Xóa sẽ xóa các từ này."; the menu shortcut lines as "Nhấn … để chuyển ngôn ngữ", naming the key as the Shortcuts toggle does (test updated); design-system glossary and accent note
- **Tickets:** the coverage check misses plain strings in AppKit calls (`NSMenuItem(title: "…")`, `addButton(withTitle:)`, `messageText`) and literals on the line after `(`; "General" stays "Chung" until the toolbar can be checked with "Cài đặt chung"; the bundle check reads PlistBuddy's indent; `test-localization.sh` builds the tests twice and runs `make app`; no runtime check of the alert strings
- **Drift and manual checks:** deviations for three test changes (each re-red at Base); panes rendered in Vietnamese, not clicked (see Definition of Done)

## Must never break

- An English Mac sees exactly today's copy (AC-002, and every existing Swift test that compares English text).
- Every Settings pane still fits without scrolling (`SettingsWindowTests` in English; the Vietnamese panes rendered and checked by eye).
- Escape still dismisses the "could not start" alert, whatever the Quit button is called.

## Failure modes

- A string added later without a Vietnamese entry shows in English: AC-003's coverage check fails the suite.

## Out of scope

- A language switch inside Rustkey, and languages other than English and Vietnamese.
- Translating the README, the release notes or the Homebrew description.
