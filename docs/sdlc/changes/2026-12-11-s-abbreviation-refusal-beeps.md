# Abbreviations beep when a change can't be saved

## Why

**Request (verbatim):** "đi lần lượt từng mục đi", for the todo item "Abbreviations: a Remove or Restore Defaults that can't be saved doesn't beep, while Learned Words beeps when a change can't be saved (design-system.md); decide whether to match". The user chose "Beep như Learned Words": every change that can't be saved beeps, as in Learned Words.

In Learned Words a change that can't be saved beeps (design-system.md). In Abbreviations only a refused Add beeps (2026-12-11-s-abbreviation-beep), so a Remove or Restore Defaults that fails to save shows only the problem line, which the user may not be looking at. The todo item's second half (a hand check that Return on a refused entry beeps once) stays in todo.md: it needs real key presses.

Two more todo items close here with no code: "A refused Add in the Abbreviations sheet doesn't beep" was done by 2026-12-11-s-abbreviation-beep, and the user chose to leave M-2 of 2026-12-11-m-learned-words-across-settings as it is.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A Remove, Restore Defaults or Import that can't be saved beeps, through `AbbreviationsSheet.beep` | Only Remove and Restore Defaults | The user's rule is "a change that can't be saved", and an Import can fail to save too |
| An Import refused for its content (a bad line, a missing or non-text file) doesn't beep | Beeping on every refusal | It answers a file chosen in a panel, not a failed save; the problem line and announcement say what is wrong, as now |

## Acceptance criteria

- **AC-001** — A Remove, Restore Defaults or Import in the Abbreviations sheet that can't be saved beeps once and announces its problem as now; one that succeeds, and an Import refused for its content, doesn't beep.
- **AC-002** — design-system.md says that a refused Add and a change that can't be saved beep, and that an Import refused for its content doesn't.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o .sdlc/.work/settings-tests && .sdlc/.work/settings-tests` |
| AC-002 | manual | A document, checked by reading it |

## Must never break

- A refused Add beeps once per click, as now.
- Every refusal is still announced to VoiceOver.

## Out of scope

- The hand check that Return on a refused entry beeps once (stays in todo.md).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — design-system.md (Abbreviations sheet's beep rule), CHANGELOG Unreleased, todo.md; no data flow changed
- [x] The change's record links the PRD section it implements — n/a: a Settings feedback detail, covered by design-system.md, not the PRD
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: a save failure can't be caused by hand without breaking the app's support folder; SettingsWindowTests breaks saving and counts beeps and announcements

## Review

**What fired:** UI (`macos/Sources/App/SettingsView.swift` is in `areas.ui`). Security and Code didn't fire.

**UI review (`sdlc:ui-reviewer`).** Round 1: **PASS**, no high or medium.
- UI-1 (low) fixed: the new paths now beep before they announce, as the other refusals do, through one helper.
- UI-2 (low) fixed: "a missing or non-text file", where "unreadable" already names the tsv's own lasting problem.
- UI-3 (low, pre-existing) ticketed in todo.md: `restoreDefaultAbbreviations` can return false without setting a problem if the built-in list fails to parse.

**Lessons filed:** None.
