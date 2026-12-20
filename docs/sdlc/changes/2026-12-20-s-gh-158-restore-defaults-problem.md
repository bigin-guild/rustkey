# Restoring default abbreviations always says why it failed

## Why

**Request (verbatim, queue row Q-001, GitHub issue #158):** "Make every false return of AppState.restoreDefaultAbbreviations() (macos/Sources/System/AppState.swift) set a matching abbreviationProblem, like importAbbreviations does, and add a unit test for the parse-failure path."

This is UI review ticket UI-3 of [2026-12-11-s-abbreviation-refusal-beeps](2026-12-11-s-abbreviation-refusal-beeps.md), in docs/sdlc/todo.md. Settings → Typing → Abbreviations, [prd.md § 7.4](../prd.md).

**Proof:** a built-in list that fails to parse (fed to `restoreDefaultAbbreviations` in a test) after a refused import leaves `abbreviationProblem == .invalidImport(line: 1)`: Restore Defaults returns false and the sheet announces the old import problem.

**Root cause:** the `guard` on the built-in list's parse returns `false` without touching `abbreviationProblem`; every other false return goes through `replaceAbbreviations`, which sets it.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A built-in list that fails to parse sets `.notSaved`, or `.notSavedUnreadable(line:)` while abbreviations.tsv is unreadable, the same problem a failed save gives | A new problem case with its own copy | Nothing changed: the previous list is still in use, which is what those lines say, and they beep as a refused save does. A new line in two languages for a path that can't happen while the built-in text parses is copy no one reads |
| The problem is a notice, not lasting: the store's `lastingProblem` is untouched, so closing the sheet shows the file's own problem again | Making it lasting | Nothing on disk changed |
| `restoreDefaultAbbreviations(from builtin: String = AbbreviationStore.builtinText)`: the test feeds a bad list through the parameter; Settings calls it as before | Mocking the FFI | The default argument is the smallest seam |

## Acceptance criteria

- **AC-001** Given a stale problem (a refused import), when Restore Defaults meets a built-in list that fails to parse, then it returns false, the list is unchanged and the problem is `.notSaved`; with abbreviations.tsv unreadable at line 2 it is `.notSavedUnreadable(line: 2)`, and closing the sheet brings back `.unreadableFile(line: 2)`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/AbbreviationsTests.swift › restoreDefaultsFailure | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AbbreviationsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/abbreviations-tests && rust/target/abbreviations-tests restoreDefaultsFailure` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased) and todo; README and design-system.md already say a Restore Defaults that can't be saved beeps and says so
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: the path can't be reached in the app while the shipped built-in list parses; driven through AppState with a broken list in AbbreviationsTests › restoreDefaultsFailure

## Must never break

- Restore Defaults with a good built-in list still replaces the list and clears the problem (editsPersist).
- A failed save still reports `.notSaved` / `.notSavedUnreadable`, and an unreadable file still shows its line after the sheet closes (failuresKeepTheList).

## Out of scope

- New copy for a broken built-in list.

## Review

**What fired:** UI (a changed path in `macos/Sources/**`). Code and security didn't: no public surface changed, and risk is low.

**Round 1.** `sdlc:ui-reviewer` PASS. No UI file changed; the sheet's Restore Defaults now beeps and announces the not-saved line, and closing the sheet brings back the file's own problem.
- L1, accepted: the line says "couldn't save" though the cause is an unreadable built-in list; ruled out new copy in `## Decisions`, since the path can't be reached while the shipped list parses.

**Lessons filed:** none.
