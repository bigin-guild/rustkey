# Escape cancels the Restore Defaults question

## Why

**Request (verbatim):** "xử lý hết luôn", to the 2026-12-22 code-health report's findings; this is CH-5.

Settings → Text → Abbreviations → Restore Defaults… asks before it removes the user's own shortcuts ([prd.md § 7.4](../prd.md)). Its Cancel button is the only one of the three questions of this kind (restore a backup, clear the learned words) that doesn't set Escape as its key itself; the two others do, with a comment saying NSAlert binds Escape only to a button titled "Cancel", not to "Hủy".

**What was measured:** on macOS 27.2.1, a probe outside the repo shows AppKit binds Escape by itself to "Cancel", and to "Hủy" when the app has a Vietnamese localization (as Rustkey does); it doesn't for "Huỷ" or for "Hủy" without one. So on this macOS Escape already cancels Restore Defaults, and this change is not a fix a user can see here. Older macOS (Rustkey supports 13 and later) is unchecked: there the missing line may be a real bug, as the old comment said. On this macOS both tests of AC-001 stay green when the key-equivalent line is deleted, so they prove the alert's shape here and the binding only on a macOS that doesn't add it itself.

**Root cause of the difference:** the three alerts are built by hand in three places, and one copy lacks the line.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| One `confirmationAlert(title:message:confirm:)` builds all three alerts: warning style, a destructive first button, a Cancel button bound to Escape. | Adding the missing line to `confirmRestore` only | The copies have drifted once already. |
| No changelog entry. | An entry under Fixed | Nothing a user can see changes on the macOS it was tried on. |

## Acceptance criteria

- **AC-001** The alert that asks before a destructive action has a warning style, a first button marked destructive with the given title, and a second button, Cancel, whose key equivalent is Escape; Restore Defaults, Restore from a backup and Clear All use it.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › confirmationAlertFailures | `mkdir -p build && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o build/settings-window-tests && build/settings-window-tests` |
| AC-001 | macos/Tests/LocalizationTests.swift › vietnameseCopy | `sh scripts/test-localization.sh vi` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — docs/sdlc/design-system.md (Abbreviations: Escape on Cancel); no README or privacy change
- [x] The change's record links the PRD section it implements — prd.md § 7.4, in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: no visible change on macOS 27.2.1 (probe above); the alert's buttons are checked by SettingsWindowTests and the Vietnamese LocalizationTests

## Must never break

- The titles, messages and button titles of the three questions, in both languages (`macos/Tests/LocalizationTests.swift`).
- Return still confirms: the first button stays the default.

## Out of scope

- The three sheets' presentation code (code-health CH-27).

## Review
UI review fired (`macos/Sources/**`). Round 1: FAIL, one high (UI-1: the English test binary gets Escape on Cancel from AppKit, so the test couldn't catch a missing binding) and one low (UI-2: a comment ended up on the wrong test function). Fixed: a Vietnamese check in LocalizationTests, the function moved, the design system's Abbreviations line. Measuring for UI-1 showed AppKit binds Escape to "Hủy" itself on macOS 27.2.1, so the record now claims no visible fix. Round 2: PASS; its three low notes on the record's wording are taken in. No lessons filed.
