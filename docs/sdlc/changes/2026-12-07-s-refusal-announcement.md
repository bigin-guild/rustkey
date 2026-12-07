# VoiceOver hears why the Learned Words and Abbreviations sheets refused an entry

## Why

**Request (verbatim):** "go ahead", to work on the open todo items. This is the item from UI review L3 of 2026-12-06-s-learned-word-marks: "Learned Words and Abbreviations sheets: VoiceOver doesn't announce why an entry was refused, only the beep; post an announcement when the line under the fields changes."

The design system asks every screen to be accessible by default. A refusal only changes the line under the fields, and focus stays in the field, so VoiceOver says nothing about it.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Each action that can be refused (Add, Remove, Import, Restore Defaults) announces the line it leaves, whenever it is refused | Announcing when the line's text changes | The same refusal twice leaves the line unchanged, and the user still needs to hear it |
| One `Announcement.post`, which the shortcut recorder's announcement also uses, replaceable in tests | A second copy of the post call | One place says how Rustkey announces |
| The sheets' actions become static functions taking the state and the draft | Leaving them as private view methods | A test can run them without driving SwiftUI |

## Acceptance criteria

- **AC-001** Given the Learned Words sheet, when Add or Remove is refused, then VoiceOver is told the line under the fields, every time; an accepted Add says nothing.
- **AC-002** Given the Abbreviations sheet, when Add, Remove or Import is refused, then VoiceOver is told the line under the fields; an accepted Add says nothing.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › refusalAnnouncementFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/settings-window-tests && rust/target/settings-window-tests` |
| AC-002 | macos/Tests/SettingsWindowTests.swift › refusalAnnouncementFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/settings-window-tests && rust/target/settings-window-tests` |

## Must never break

- The beep on a refused learned word and on a refused shortcut stays.
- The shortcut recorder still announces a refused shortcut.
- The line under the fields shows the same text as before.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased), todo (the item moved to Done, one ticket added), design-system.md (both sheets: VoiceOver hears each refusal)
- [x] The change's record links the PRD section it implements — ## Why: the todo item from UI review L3 of 2026-12-06-s-learned-word-marks
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: what VoiceOver says can't be heard by an automated check; `SettingsWindowTests` runs each sheet action against a real `AppState` (with folders replaced by files to make saving fail) and records every announcement posted; `scripts/test-shell.sh` passes and `make app` builds

## Review

**What fired:** UI (the diff touches `macos/Sources`). Code and security didn't: no public surface changed, the diff is small, and risk is low. The UI review ran without asking.

**UI, round 1.** `sdlc:ui-reviewer` PASS. Its mediums were in code this change touched, so they're fixed:
- M1: the update result posted its own announcement. Fixed: it goes through `Announcement.post`, still only for a check the user started.
- M2 (unconfirmed): the announcement targeted the key window, which may be nil right after the Import panel or the Restore alert closes. Fixed without settling it: `Announcement.post` targets the app, as the update result already did.
- M3: a learned word that couldn't be removed showed "not saved" without the beep the design system asks for. Fixed.
- L2, fixed: the test also covers an abbreviation refused twice and Restore Defaults.
- L1, no change: only a broken built-in list could make Restore Defaults fail silently, and the bundled list parses.
- L3, ticketed in todo: a refused abbreviation Add doesn't beep. That predates this change.
- The proposed design-system lines are added: both sheets say VoiceOver hears each refusal.

**Lessons filed:** none.
