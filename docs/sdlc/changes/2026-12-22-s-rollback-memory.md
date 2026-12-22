# The input method remembers a rolled-back word as Rustkey does

## Why

**Request (verbatim):** "xử lý hết luôn", to the 2026-12-22 code-health report's findings; this is CH-4.

A word rolled back with Escape is learned on the second Escape ([prd.md § 6](../prd.md); the list of words rolled back once is held in memory only, [constitution § III](../constitution.md)). The rule is written twice: `AppState.escapeRolledBack` for Rustkey's own key tap, and `InputMethodState.escapeRolledBack` (`macos/InputMethod/InputController.swift`) for the Rustkey input source used in browsers. The two differ:

| Case | Rustkey's tap | Input source |
|---|---|---|
| The second Escape can't save the word | keeps the first Escape, so the next one tries again | forgets it, so two more Escapes are needed |
| "Escape gives back the typed keys" turned off | forgets the words rolled back once | keeps them |
| Clear All in Learned Words | forgets them | keeps them |

**Root cause:** two hand-written copies of one rule.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| One `RollbackMemory` value (in `AppState.swift`, which both binaries compile) holds the list and the rule; both callers use it. | A new source file | Every build and test script lists its Swift sources by hand; a type beside `LearnedWords` needs no script change. |
| The input source forgets its list when a reload finds the Escape setting off, or finds the learned words emptied. | A notification that says what changed | The settings notification carries no text on purpose (`SharedSettings.post`). An emptied list is how Clear All looks from the input source. |

## Acceptance criteria

- **AC-001** `RollbackMemory`: the first Escape over some keys returns false and learns nothing; the second calls `learn` and returns its result; when `learn` fails the keys are still held, so the next Escape learns; after `forget()` the next Escape is a first one; only the last 100 keys are held.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/LearnedWordsTests.swift › rollbackMemoryFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && mkdir -p build && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o build/learned-words-tests && build/learned-words-tests` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG.md (Unreleased); the README's privacy paragraph already covers both paths ("the last 100 words you rolled back once with Escape are held in memory")
- [x] The change's record links the PRD section it implements — prd.md § 6 and constitution § III, in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: the three cases need the installed input source in a browser with a save that fails; the rule is checked by `rollbackMemoryFailures`, the app and input method build (`scripts/build.sh`), and the input method's scripts pass (test-input-controller, test-shared-settings, test-input-method-bundle)

## Must never break

- Rustkey's own tap: `escapeLearnFailures` and `escapeForgetFailures` in `macos/Tests/LearnedWordsTests.swift` pass unchanged.
- The rolled-back keys are never written to disk or logged.

## Out of scope

- A unit test of the input source's wiring: `InputController.swift` is compiled only into the input method's bundle. Its three changed lines are checked by reading.

## Review
UI review fired (`macos/Sources/**`; no view changes). Round 1: PASS, no high or medium. Two low notes, both from inferring Clear All from an emptied list, accepted as decided above: removing the last learned word one by one, or importing an empty list, also makes the input source forget its rolled-back words (one extra Escape, nothing lost), and two changes delivered as one reload are seen only as their end state. No lessons filed.
