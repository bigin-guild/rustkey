# Clear All that can't be saved says so

## Why

**Request (verbatim):** "xử lý nốt đi"; this is the note the UI review of [2026-12-22-s-clear-learned-words-private](2026-12-22-s-clear-learned-words-private.md) left in the todo file.

In Settings → Learned Words, a change that can't be saved beeps and shows its reason under the field ([design-system.md](../design-system.md), Learned Words sheet). Remove does; Clear All doesn't: when the empty list can't be written, the words stay in the list and nothing is said, so the button looks broken.

**Proof:** `refusalAnnouncementFailures` in `macos/Tests/SettingsWindowTests.swift` learns a word, makes the folder read-only and clears: the words stay, and before the fix nothing is announced or shown.

**Root cause:** `AppState.clearLearnedWords()` drops the result of `LearnedWords.clear()`, and the sheet's `confirmClear()` clears the problem line whatever happened.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `clearLearnedWords()` returns whether the list was cleared; the sheet's new `clear(draft:in:)` beeps and shows "Rustkey couldn't save the learned words. The list is unchanged." on false. | A message of its own | The words are still there, which is what the existing line says; Remove uses it for the same failure. |

## Acceptance criteria

- **AC-001** A Clear All that can't be saved keeps the words, shows the not-saved line under the field and announces it to VoiceOver; a Clear All that is saved empties the list, shows no problem and announces nothing.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › refusalAnnouncementFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && mkdir -p build && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $settings_window_sources $test_support macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o build/settings-window-tests && build/settings-window-tests` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG.md (Unreleased); design-system.md already asks for this of every change that can't be saved; todo.md line ticked
- [x] The change's record links the PRD section it implements — design-system.md (Learned Words sheet), in Why; the PRD has no line on a failed save
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: needs a learned-words folder that can't be written under the running app; `refusalAnnouncementFailures` drives the sheet's own handler against a read-only folder

## Must never break

- Remove and Add in Learned Words refuse as before (`refusalAnnouncementFailures`, unchanged lines).
- Clear All still asks first, and Escape still cancels it (`confirmationAlertFailures`).

## Out of scope

- A beep that tests can count in Learned Words: the sheet calls `NSSound.beep()` directly, as its other refusals do.

## Review
UI review fired (`macos/Sources/**`). Round 1: PASS, no high or medium. One low note, older than this change, fixed here: design-system.md gave the Clear All button's VoiceOver label as "Clear learned words"; the code and its Vietnamese string say "Clear all learned words", and the doc line now does too. No lessons filed.
