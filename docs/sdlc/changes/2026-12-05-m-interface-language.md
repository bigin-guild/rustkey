# Interface language in Settings

## Why

**Request (verbatim):** "should we add into settings?" (about changing the app's language), then "define then stop". The user agreed to the recommendation: a picker in Settings that uses the same setting as macOS.

Since #20 Rustkey shows Vietnamese when macOS prefers Vietnamese, for the whole Mac or for Rustkey alone under System Settings → General → Language & Region → Applications. Many Rustkey users run macOS in English but want their Vietnamese typing tool in Vietnamese, and few know about the per-app setting. A choice in Rustkey's own Settings puts it where they look. This extends the Settings window of prd.md § 7.4.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Settings → General gets an "Interface language" picker (menu style): Follow macOS (default), Tiếng Việt, English. The two languages are named in their own language in both interfaces | A radio group; translating the language names | A menu keeps General short; a user who can't read the current language still finds their own |
| The picker reads and writes `AppleLanguages` in Rustkey's own preferences domain (`dev.rustkey.app`): Tiếng Việt → `["vi"]`, English → `["en"]`, Follow macOS → the key removed. The global domain is never touched | A Rustkey key (`rustkey.interfaceLanguage`) that the app applies itself | It is the key System Settings' per-app list writes, so both places always show the same choice and nothing has to be kept in step |
| Reading: only Rustkey's own persistent domain counts (`persistentDomain(forName:)`), not `object(forKey:)`, which also returns the Mac-wide list. A first entry starting `vi` reads as Tiếng Việt, `en` as English; absent or any other language as Follow macOS | Reading through `UserDefaults.object(forKey:)` | That lookup falls through to the global domain, so Follow macOS could never be told apart from a choice |
| The language applies at launch, so a change shows a footer "Rustkey restarts to change its language." and a "Restart Now" button; both go away when the choice is set back to the language running now | Switching live; restarting without asking | Strings and SwiftUI panes are loaded at launch; a restart the user didn't ask for drops the word being typed |
| Restart Now starts `/bin/sh -c` with a command that waits until this process ID has exited, then runs `open` on the app's bundle path, and then quits Rustkey. The command is built by a pure function with the PID and path as arguments, the path passed as a positional argument, never spliced into the script | `open -n` before quitting; `NSWorkspace.openApplication` before quitting | The single-instance guard (#12) makes a second copy quit while the first still runs; a path in the script text would break on quotes |
| `AppState` gets `interfaceLanguage` (published) and `setInterfaceLanguage(_:)`, with the domain name injectable (`languageDomain`, default the bundle ID) so tests use a throwaway suite | A separate store type | Every other setting lives in `AppState` |

## Acceptance criteria

- **AC-001** Given Settings → General, then an "Interface language" picker offers Follow macOS, Tiếng Việt and English, with Follow macOS when nothing is set; the two language names read the same in the English and Vietnamese interfaces.
- **AC-002** Given the picker, when Tiếng Việt is chosen then Rustkey's own domain holds `AppleLanguages = ["vi"]`; English → `["en"]`; Follow macOS → no `AppleLanguages` in Rustkey's domain; the global domain's `AppleLanguages` is unchanged in every case.
- **AC-003** Given `AppleLanguages` already set in Rustkey's domain (as System Settings' per-app list leaves it), when Settings opens then the picker shows it: `["vi"]` and `["vi-VN"]` → Tiếng Việt, `["en-GB"]` → English, `["fr"]` or nothing → Follow macOS.
- **AC-004** Given a choice different from the language running now, then General shows the restart footer and Restart Now; set back to the running language, both go away.
- **AC-005** Given Restart Now, then the relaunch command waits for this process ID to exit and then opens the app's bundle path, the path reaching the shell as an argument (a path with a quote or a space still opens), and Rustkey quits.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/InterfaceLanguageTests.swift › pickerChoices | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/InterfaceLanguageTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/interface-language-tests && rust/target/interface-language-tests pickerChoices` |
| AC-002 | macos/Tests/InterfaceLanguageTests.swift › choiceWritesOwnDomain | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/InterfaceLanguageTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/interface-language-tests && rust/target/interface-language-tests choiceWritesOwnDomain` |
| AC-003 | macos/Tests/InterfaceLanguageTests.swift › existingValueIsShown | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/InterfaceLanguageTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/interface-language-tests && rust/target/interface-language-tests existingValueIsShown` |
| AC-004 | macos/Tests/InterfaceLanguageTests.swift › restartNoticeFollowsChoice | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/InterfaceLanguageTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/interface-language-tests && rust/target/interface-language-tests restartNoticeFollowsChoice` |
| AC-005 | macos/Tests/InterfaceLanguageTests.swift › relaunchWaitsThenOpens | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/InterfaceLanguageTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/interface-language-tests && rust/target/interface-language-tests relaunchWaitsThenOpens` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README § Menu bar and Settings, design-system.md (General sections, Language), CHANGELOG Unreleased
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4 (Settings window)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — General pane rendered in vi and en, with and without a pending restart, and checked by eye; the relaunch command run against a live process (AC-005). Restart Now clicked by the owner in a `make app` build: Rustkey quit and reopened.

## Must never break

- The language chosen in System Settings' per-app list keeps working, and shows in the picker (AC-003).
- Every user-visible string has a Vietnamese entry (`sh scripts/test-localization.sh coverage`), and the English copy tests pass.
- Every Settings pane still fits without scrolling (`SettingsWindowTests`; the Vietnamese General pane rendered and checked by eye).
- Only one copy of Rustkey reads the keyboard at a time, also across Restart Now.

## Failure modes

- `open` fails after Rustkey has quit (the app was moved or deleted meanwhile): nothing reopens; the user opens Rustkey by hand. The relaunch runs from the bundle path read at the moment of the click.

## Out of scope

- Languages other than English and Vietnamese, and switching without a restart.

## Review

**What fired:** UI only (the diff touches `areas.ui`, `macos/Sources/**`). Security didn't fire (risk low, no sensitive area, no untrusted input; the relaunch passes the PID and path to `/bin/sh` as arguments, never as script text). Code didn't fire (Public Surface none, 2 source files). Ran without asking: low risk.

**UI review (`sdlc:ui-reviewer`, opus), round 1: PASS.** No high findings. Fixed anyway, since they were cheap and in code this change touched:
- U-1 (medium): the picker sat in a section with no header, so it read as part of "Menu bar". It now has its own "Language" / "Ngôn ngữ" section; design-system.md lists it.
- U-2 (low): the footer read as if Rustkey restarts on its own. It's now "Restart Rustkey to change its language." / "Khởi động lại Rustkey để đổi ngôn ngữ." (The Decisions table above quotes the first wording.)
- U-3 (low): the Vietnamese "Restart Now" is now "Khởi động lại ngay", not the same word as the Startup header.
- U-4 (low): an empty footer could leave a gap. The footer is now only there with the restart row. Rendered: General is 470 pt with nothing pending and 539 pt with a restart pending (en).
- U-5: "Tiếng Anh" (Default language) next to "English" (Interface language) in the Vietnamese pane is the recorded decision. No change.

`verify.py` passed after the fixes, so no round 2 ran.

**Drift:** `macos/Tests/LocalizationTests.swift` now checks the language names and restart copy under vi and en (AC-001). `InterfaceLanguageTests.swift` changed its expected footer for U-2: deviation recorded, red again at Base.

**Manual checks:** the General pane rendered off-screen in vi and en, with and without a pending restart. It fits without scrolling, and the language names are verbatim in both. The full Swift suite `scripts/test-shell.sh` passes (it now includes the interface-language tests). Restart Now's command was run against a real process in AC-005's test: it waits for the PID to exit, then opens a path with a quote and a space. The owner then clicked Restart Now in a `make app` build: Rustkey quit and reopened.

**Tickets:** none.

**Lessons filed:** None.
