# Clear All leaves the learned-words file readable by the user alone

## Why

**Request (verbatim):** "xử lý nốt đi", to the leftovers listed after the 2026-12-22 code-health fixes; this one is "`LearnedWords.clear()` writes the empty file without mode 0600, unlike the other saves".

The learned words are stored under `~/Library/Application Support/` ([constitution § III](../constitution.md)), and every save closes the file to other users (`writePrivate`: mode 0600). Clear All in Learned Words replaces the file with an empty one through a plain atomic write. That write keeps the mode the file already had, so a file Rustkey saved stays 0600; but a file that was open to others (copied in by hand, or restored by a tool that doesn't keep modes) stays open after Clear, where any save would have closed it.

**Proof:** `clearKeepsTheFilePrivateFailures` in `macos/Tests/LearnedWordsTests.swift` learns a word, sets the file to 0644, clears, and reads the mode back: 0644 before the fix. (The first version of the test, without the 0644 step, passed before the fix: that is how the atomic write was found to keep the mode.)

**Root cause:** `LearnedWords.clear()` calls `Data().write(to:options:)` itself instead of the `writePrivate` helper the saves use.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `clear()` writes the empty file with `writePrivate`. | Deleting the file | An empty file that replaces the old one atomically is how Clear reports an unwritable folder; a delete would change that path for no gain. |
| The same change tidies three tests that left files in the temporary folder, and one compiler warning in a test. | A change of their own | Test-only, no behaviour: a second record would say nothing. |

## Acceptance criteria

- **AC-001** After Clear All, `learned_words.txt` is empty and has mode 0600, also when it was 0644 before; a list that was never saved still gets no file from Clear.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/LearnedWordsTests.swift › clearKeepsTheFilePrivateFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && mkdir -p build && . ./scripts/swift-sources.sh && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources $test_support macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o build/learned-words-tests && build/learned-words-tests` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG.md (Unreleased); the README makes no claim about the file's mode
- [x] The change's record links the PRD section it implements — constitution § III, in Why (the PRD has no line on the file's mode)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: nothing on screen changes; the file's mode after Clear is read back by `clearKeepsTheFilePrivateFailures`

## Must never break

- Clear on a folder that can't be written still reports failure and keeps the words (`failureModeFailures`).
- Saves keep mode 0600 and the folder 0700.

## Out of scope

- The mode of `abbreviations.txt` and of a backup file: both already go through a private write.

## Review
UI review fired (`macos/Sources/**`; no view changes). Round 1: PASS, nothing to fix in this change. One medium note on code this change doesn't touch, filed in [todo.md](../todo.md): a Clear All that can't be saved keeps the words without a beep or a message. No lessons filed.
