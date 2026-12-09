# Settings opens on Typing, and Typing and General are shorter

## Why

**Request (verbatim):** "chuyển default language trong settings sang tab Typing, chuyển tab general về kế cuối để đưa tab typing lên đầu" — then: "tab typing và general khá dài, cần review lại layout để gọn hơn".

Typing is what users open Settings for, so it comes first and holds the default language too; General (startup, menu bar, interface language, backup) moves to the second-to-last tab. Both panes are long: five sections in General, four in Typing with two radio groups and a long footer.

**The user's words:** approved this layout: tabs Typing, Shortcuts, Learned Words, General, About. Typing: Language (default language, remembered apps), Input method (Telex | VNI and Old | New tone as one-row segmented pickers, the two Quick toggles, their details in tooltips), Text (capitalize, abbreviations). General: one section (open at login, language badge, interface language; footers only when the user has something to do) and Backup.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Method and tone are segmented pickers with their label, in the Input method section | radio groups in their own sections | one row each; the user approved it |
| The Quick Telex and Quick consonants details move to each toggle's help (tooltip); the selected method's example sits under the Method picker, and "Telex only" under each Quick toggle while VNI is chosen | the long shared footer; one footer line for both (built first) | the footer was the longest text in Typing; the user asked for each line beside its item |
| The capitalize explanation moves to the toggle's help; the Text section's footer is the abbreviations line (which also carries its problems) | two footers in one section | a grouped Form section has one footer |
| General's first section has no header and a footer only when the user must act: a login item problem, awaiting approval, a copy outside Applications, or a restart for the interface language | the always-on "Starts Rustkey when you log in…" footer | the user asked for a shorter pane; the routine line repeats the toggle |
| `SettingsTab` order is the tab order, so a new window opens on Typing | a separate first-tab setting | one source for order and default |

## Acceptance criteria

- **AC-001** The tabs are, in order, Typing, Shortcuts, Learned Words, General, About (each with its icon), and Settings opens on Typing.
- **AC-002** General shows the startup footer only when the user must act (awaiting approval, a refused add or remove, a copy outside Applications), not for an enabled or plain off item.
- **AC-003** The new copy reads, in English and Vietnamese: the "Text" section ("Văn bản"), the selected method's example under the Method picker, "Telex only" under each Quick toggle while VNI is chosen, and the Quick Telex and Quick consonants help; every string the panes use is translated and none is left unused.
- **AC-004** Each tab still fits the window without scrolling, 380 pt wide, and the window refits when a tab or a pane's rows change.
- **AC-005** In the built app: Typing shows Language, Input method and Text as approved, the default language and remembered apps work there, General shows its section and Backup, and both are visibly shorter.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › main (tab labels, symbols, opening tab) | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/settings-window-tests && rust/target/settings-window-tests` |
| AC-002 | macos/Tests/LoginItemReviewTests.swift › theFooterShowsOnlyWhenTheUserMustAct | `sh scripts/test-login-item.sh` |
| AC-003 | macos/Tests/LocalizationTests.swift › vietnameseCopy, englishCopy | `sh scripts/test-localization.sh vi && sh scripts/test-localization.sh en && sh scripts/test-localization.sh coverage` |
| AC-004 | macos/Tests/SettingsWindowTests.swift › main (widths, fitting heights) | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/settings-window-tests && rust/target/settings-window-tests` |
| AC-005 | manual | the panes' look is checked in the running app |

## Definition of Done

- [ ] README and docs updated where behaviour or the privacy claims changed
- [ ] The change's record links the PRD section it implements
- [ ] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists)

PRD: [§ 7 Swift Shell](../prd.md#7-swift-shell--thiết-kế-chi-tiết) (Settings).

## Must never break

- Every setting keeps its key, its default and what it does; only where it sits changes.
- The Settings window is built only when opened and never scrolls (constitution §IV, design-system.md).
- A login item problem or the restart for a new interface language is always shown.

## Out of scope

- The Shortcuts, Learned Words and About tabs.
- Renaming settings or their stored keys.

## Review

- **Recommended and chosen:** UI, because the diff touches `areas.ui` (`macos/Sources/**`); chosen by the trigger list (low risk, not asked). Code did not fire (no public surface, one source file, under 300 lines).
- **Verdicts:** UI → `.sdlc/.work/findings/2026-12-09-m-settings-layout/ui-reviewer-r1.md` PASS (no high).
- **Fixed:** UI-1 (the Vietnamese row label "Method" read "Kiểu gõ" like its header; now "Cách gõ"), UI-2 (under VNI the disabled Quick toggles had no visible reason; each now shows "Telex only" under its label and the window refits on a method change: `SettingsWindowTests` VNI refit case, `vietnameseCopy`/`englishCopy`). After seeing the shared footer the user asked for each line beside its item: the method example sits under the Method picker, and the footer is gone, UI-5 (the design system's tab icon order).
- **Tickets:** UI-4 (`LoginItemCopy.needsAction` repeats `footer`'s cases, and `footer`'s routine "Starts Rustkey when you log in…" line no longer reaches the screen; fold them into one `String?`). Filed in `docs/sdlc/todo.md`.
- **Drift and manual checks:** Base moved from a40176d to 969f189 after PR #95 changed the same files (reapplied without conflicts); `test-change` lines for `LoginItemReviewTests.swift` (the refit test reads General by index), `LocalizationTests.swift` and `SettingsWindowTests.swift`, each re-run red at Base. UI-3 (rules only on hover, as approved) and AC-005: to be tried by hand in the built app before Ship.

