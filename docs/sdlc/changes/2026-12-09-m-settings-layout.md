# Settings opens on Typing, and Typing and General are shorter

## Why

**Request (verbatim):** "chuyển default language trong settings sang tab Typing, chuyển tab general về kế cuối để đưa tab typing lên đầu" — then: "tab typing và general khá dài, cần review lại layout để gọn hơn".

Typing is what users open Settings for, so it comes first and holds the default language too; General (startup, menu bar, interface language, backup) moves to the second-to-last tab. Both panes are long: five sections in General, four in Typing with two radio groups and a long footer.

**The user's words:** approved this layout: tabs Typing, Shortcuts, Learned Words, General, About. Typing: Language (default language, remembered apps), Input method (Telex | VNI and Old | New tone as one-row segmented pickers, the two Quick toggles, their details in tooltips), Text (capitalize, abbreviations). General: one section (open at login, language badge, interface language; footers only when the user has something to do) and Backup. Later, in edits the user made outside the session and kept at the handover ("cập nhật tiêu chí trong change file cho tab Text và Updates"): a Text tab replaces Learned Words, Escape restore moves to Shortcuts, Updates move from About to General, and the window widens to 420 pt.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Method and tone are segmented pickers with their label, in the Input method section | radio groups in their own sections | one row each; the user approved it |
| The Quick Telex and Quick consonants details move to each toggle's help (tooltip); the selected method's example sits under the Method picker, and "Telex only" under each Quick toggle while VNI is chosen | the long shared footer; one footer line for both (built first) | the footer was the longest text in Typing; the user asked for each line beside its item |
| Capitalize sentences has its own "Formatting" section in the Text tab, its explanation that section's footer; the abbreviations section's footer is the abbreviations line (which also carries its problems) | two footers in one section; the explanation in a tooltip (built first) | a grouped Form section has one footer; the handover edits gave capitalize its own section |
| General's first section, "App", has a footer only when the user must act: a login item problem, awaiting approval, a copy outside Applications, or a restart for the interface language | the always-on "Starts Rustkey when you log in…" footer | the user asked for a shorter pane; the routine line repeats the toggle |
| `SettingsTab` order is the tab order, so a new window opens on Typing | a separate first-tab setting | one source for order and default |
| A Text tab (replacing Learned Words) holds Abbreviations, Learned words (Clear All… inside its Edit sheet, with confirmation) and Capitalize sentences; "Escape gives back the typed keys" moves to Shortcuts; Updates (the daily check, Check for Updates…, its result) move from About to General; About keeps only static information; the window is 420 pt wide | Learned Words as its own tab; Updates in About | the user's edits outside the session, kept at the handover: text features sit together, Escape restore is a key behaviour, and About stays static |

## Acceptance criteria

- **AC-001** The tabs are, in order, Typing, Shortcuts, Text, General, About (each with its icon), and Settings opens on Typing.
- **AC-002** General shows the startup footer only when the user must act (awaiting approval, a refused add or remove, a copy outside Applications), not for an enabled or plain off item.
- **AC-003** The new copy reads, in English and Vietnamese: the "Text" tab ("Văn bản"), the selected method's example under the Method picker, the Quick Telex and Quick consonants examples and help, "Telex only" under each Quick toggle while VNI is chosen, the learned words count ("1 word"), the Escape footer on Shortcuts, and the abbreviations footer with the privacy line; every string the panes use is translated and none is left unused.
- **AC-004** Each tab still fits the window without scrolling, 420 pt wide, and the window refits when a tab or a pane's rows change (VNI's "Telex only" lines, Escape restore turned off).
- **AC-005** In the built app: Typing shows Language and Input method, and the default language and remembered apps work there; Shortcuts shows the Escape toggle; Text shows Abbreviations, Learned words (Clear All… in its sheet, with confirmation) and Capitalize sentences; General shows App, Backup and Updates; About shows only static information; Typing and General are visibly shorter.
- **AC-006** General holds Updates: opening it makes no request, Check for Updates… makes one, and the window grows to fit the result.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › main (tab labels, symbols, opening tab) | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/settings-window-tests && rust/target/settings-window-tests` |
| AC-002 | macos/Tests/LoginItemReviewTests.swift › theFooterShowsOnlyWhenTheUserMustAct | `sh scripts/test-login-item.sh` |
| AC-003 | macos/Tests/LocalizationTests.swift › vietnameseCopy, englishCopy | `sh scripts/test-localization.sh vi && sh scripts/test-localization.sh en && sh scripts/test-localization.sh coverage` |
| AC-004 | macos/Tests/SettingsWindowTests.swift › main (widths, fitting heights) | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/settings-window-tests && rust/target/settings-window-tests` |
| AC-005 | manual | the panes' look is checked in the running app |
| AC-006 | macos/Tests/UpdateCheckTests.swift › main (General makes no request; the window grows for the result) | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/update-check-tests && rust/target/update-check-tests` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (Settings tabs, updates, abbreviations, capitalize), SECURITY.md, the website FAQ, CHANGELOG, design-system.md, prd.md, constitution §III wording
- [x] The change's record links the PRD section it implements — PRD § 7 Swift Shell (Settings), below
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the real Settings window rendered tab by tab in English and Vietnamese at 420 pt (AC-005)

PRD: [§ 7 Swift Shell](../prd.md#7-swift-shell--thiết-kế-chi-tiết) (Settings).

## Must never break

- Every setting keeps its key, its default and what it does; only where it sits changes.
- The Settings window is built only when opened and never scrolls (constitution §IV, design-system.md).
- A login item problem or the restart for a new interface language is always shown.

## Out of scope

- Renaming settings or their stored keys.

## Review

- **Recommended and chosen:**
  - First review, on the other Mac: UI only. It fired on `areas.ui` (`macos/Sources/**`), and Code didn't fire.
  - After the handover edits: code review (308 added code lines, over 300) and UI review (`areas.ui`). Chosen from the trigger list (low risk, not asked).
- **Verdicts:**
  - First UI review, before the handover: PASS. Its findings were fixed: "Cách gõ" for Method, "Telex only" under each Quick toggle with a refit, the per-item lines the user asked for, and the tab icon order. Its UI-4 is a ticket.
  - After the handover: `.sdlc/.work/findings/2026-12-09-m-settings-layout/ui-reviewer-r1.md` → PASS.
  - Code review: `code-reviewer-r1.md` (built-in `code-review`, rated by me) → FAIL — CR-1; `code-reviewer-r2.md` → PASS.
- **Fixed:**
  - **CR-1 and CR-2 (medium, bug):** user docs still sent people to Settings → About for updates, and to Typing for Abbreviations and Capitalize sentences. README, SECURITY.md, the website FAQ (visible and hidden text, EN and VI) and the PRD now say General and Text. Constitution §III got the same path fix, as a wording-only amendment (v1.5.1); the rule is unchanged.
  - **CR-4:** code comments named About.
  - **UI-1:** two Decisions rows reworded to match the code.
  - **UI-2:** the "Updates" row repeated its section header; the button now stands alone.
  - **UI-3:** "Clear All…" now has the spoken name "Clear all learned words" ("Xóa tất cả từ đã học"). The localization coverage test still passes.
  - **UI-4:** the Remembered apps sheet is described under Typing in `design-system.md`.
  - **UI-5, UI-6:** stale comments fixed.
  - **UI-7:** the CHANGELOG entry is reworded for users.
- **Tickets:**
  - UI-4 from the first review (`LoginItemCopy.needsAction` repeats `footer`'s cases), in `docs/sdlc/todo.md`.
  - UI-8: a lasting abbreviations problem hides the learned-words privacy line.
  - CR-3: "Check for Updates…" sits at the row's leading edge. It looked right in the renders.
- **Drift and manual checks:**
  - **Deviations:** every line is in the state file's `## Deviations`.
    - Base moved to 969f189 after #95.
    - The `test-change` lines for the three locked tests, before and after the handover, each re-run red at Base.
    - The handover commit carried edits made outside the session (the Text tab, Escape restore on Shortcuts, Updates in General, 420 pt). AC-001, AC-003, AC-004 and AC-005 were reworded for them and AC-006 added; the user accepted it.
    - The owner was handed over to the Mac mini, and the red runs were recorded again there.
    - Swift builds on the Mac mini use `DEVELOPER_DIR` pointing at Xcode.app.
    - The review fixes' file lines.
  - **UpdateCheckTests:** reported failing at the handover commit ("the window did not grow for the result"). On the Mac mini it passed 10 times out of 10 with Xcode's toolchain.
  - **AC-005:** checked by rendering every tab of the real Settings window at 420 pt in English and Vietnamese. Typing shows Language and Input method; Shortcuts shows the Escape toggle; Text shows Dictionary and Formatting; General shows App, Backup and Updates; About is static. Nothing scrolls, and the Method example sits under its label like the Quick toggles' lines.
- **Lessons filed:** [knowledge/gotchas/swiftui-macros-need-xcode.md](../../../knowledge/gotchas/swiftui-macros-need-xcode.md)

