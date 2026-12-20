# A refused Add in Abbreviations beeps

## Why

**Request (verbatim):** "đi lần lượt từng mục đi", for the todo item "A refused Add in the Abbreviations sheet doesn't beep, while the Learned Words sheet and the shortcut recorder do; decide whether every refusal there beeps and say so in design-system.md". The user chose "Beep khi Add bị từ chối": beep when Add is refused.

A refused Add only changes the problem line under the fields, which the user may not be looking at. Learned Words and the shortcut recorder beep for the same kind of refusal. This change makes Abbreviations match them.

The todo item for `UpdateInstall.runningTeam()`, measured and closed without a code change, rides along in `docs/sdlc/todo.md`.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Only a refused Add beeps; a refused Import, Remove or Restore Defaults shows and announces its problem line as now | Beeping on every refusal | The user's choice. Add answers what the user just typed, as Learned Words' Add and the shortcut recorder do |
| The beep goes through `AbbreviationsSheet.beep`, a closure that defaults to `NSSound.beep` | Calling `NSSound.beep()` inline | A test can count it; a sound leaves no state to read |

## Acceptance criteria

- **AC-001** — A refused Add in the Abbreviations sheet beeps once per click, and an Add that is accepted doesn't beep.
- **AC-002** — A refused Import, Remove or Restore Defaults doesn't beep.
- **AC-003** — design-system.md says that a refused Add beeps and the other refusals don't.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o .sdlc/.work/settings-tests && .sdlc/.work/settings-tests` |
| AC-002 | macos/Tests/SettingsWindowTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o .sdlc/.work/settings-tests && .sdlc/.work/settings-tests` |
| AC-003 | manual | A document, checked by reading it |

## Must never break

- Every refusal is still announced to VoiceOver, every time.
- A refused Add keeps what the user typed in the fields.

## Out of scope

- Beeps anywhere else in Settings.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — design-system.md (Abbreviations sheet); todo.md
- [x] The change's record links the PRD section it implements — n/a: a consistency fix in Settings with no PRD section of its own; the request is the todo item quoted in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: a beep can't be heard from here; SettingsWindowTests counts it, and a hand check of Return on a refused entry is in todo.md

## Review

**What fired:** UI (the diff touches `areas.ui`). Security and Code didn't fire.

**UI review (`sdlc:ui-reviewer`, round 1): PASS**, no high. UI-2 (low) is fixed: the beep now comes before the announcement, the order Learned Words and the shortcut recorder use. UI-4 (low) is fixed: design-system.md rewrapped. Two findings are a ticket in todo.md: UI-1 (medium), because a Remove or Restore Defaults that can't be saved doesn't beep in Abbreviations while Learned Words beeps for an unsaved change, which is outside the user's choice to beep only on a refused Add; and UI-3 (low), the hand check that Return on a refused entry beeps once.

**Lessons filed:** None.
