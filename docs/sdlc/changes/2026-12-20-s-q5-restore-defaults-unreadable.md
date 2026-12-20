# Restore Defaults keeps the unreadable-file notice after a failed save

## Why

**Request (verbatim, queue row Q-005, todo:cc71c7d6d9):** "Make a Restore Defaults refused because the built-in list doesn't parse set `.notSavedUnreadable(line:)` instead of `.notSaved` when abbreviations.tsv was unreadable at launch, as a failed save does, so the sheet keeps the unreadable-file notice."

This comes from UI review finding UI-1 on [2026-12-20-s-gh-158-restore-defaults-problem](2026-12-20-s-gh-158-restore-defaults-problem.md). The sheet is Settings → Typing → Abbreviations, described in [prd.md § 7.4](../prd.md).

**Proof:** in this case, abbreviations.tsv fails to parse at line 2 at launch, and a save into a read-only folder has already failed, which leaves `.notSavedUnreadable(line: 2)`. A Restore Defaults whose built-in list fails to parse then sets `.notSaved`, and the sheet drops the unreadable-file notice. `AbbreviationsTests › restoreDefaultsFailureAfterFailedSave` fails with `notSaved`.

**Root cause:** `restoreDefaultAbbreviations` works out the unreadable line from `lastingProblem` and only matches `.unreadableFile`. After a failed save, `lastingProblem` is `.notSavedUnreadable`, so it falls through to `.notSaved`. A failed save uses the store's own `unreadableLine` instead, which is set from launch until a save succeeds.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The store gives one `notSavedProblem` (`unreadableLine` → `.notSavedUnreadable`, else `.notSaved`), used both by a failed save and by a refused Restore Defaults | Also matching `.notSavedUnreadable` in AppState's `if case` | One rule in one place: both paths stay the same however `lastingProblem` changes |

## Acceptance criteria

- **AC-001** Given abbreviations.tsv unreadable at line 2 at launch and a failed save, when Restore Defaults meets a built-in list that fails to parse, it returns false and the list is unchanged. The problem is `.notSavedUnreadable(line: 2)` and is still that after the sheet closes.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/AbbreviationsTests.swift › restoreDefaultsFailureAfterFailedSave | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AbbreviationsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/abbreviations-tests && rust/target/abbreviations-tests restoreDefaultsFailureAfterFailedSave` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased); README and design-system.md already say that a Restore Defaults that can't be saved beeps and says so
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: the app can't reach this path while the shipped built-in list parses; the test drives it through AppState with a broken list

## Must never break

- A failed save still reports `.notSaved` / `.notSavedUnreadable` (failuresKeepTheList).
- A broken built-in list with no failed save still reports `.notSaved`, or `.notSavedUnreadable` when the file is unreadable, and closing the sheet brings back the file's own problem (restoreDefaultsFailure).

## Out of scope

- New copy for a broken built-in list.

## Review

**What ran:** a UI review, because a changed path is under `macos/Sources/**`. No code or security review: no public surface changed, and risk is low.

**Round 1.** `sdlc:ui-reviewer` PASS, with no findings. No view file changed. The sheet now shows the existing "couldn't save … and line N can't be read" text, still beeps through `refuseIfNotSaved`, and keeps the notice after the sheet closes.

**Lessons filed:** none.
