# Learned words and a personal dictionary

## Why

**Request (verbatim):** "Learning and a personal dictionary for auto-restore (prd.md §6.1 mechanism 2, §6.4 layer 3): when the user Escape-rolls back a word, remember it as English and keep it English at word end from then on; persist learned words locally under ~/Library/Application Support/Rustkey/ (constitution §III), load them into the FFI at startup, and give Settings a way to see the count and clear them. The engine stays pure; the shell owns the file. Manual add/edit of dictionary words is a follow-up."

Auto-restore cannot know an English word that renders as a valid Vietnamese syllable unless it is on a list (prd.md §6.3). Escape already restores such a word once; this change remembers it, so the fix is permanent. Learned words are stored locally, only for words the user explicitly Escape-rolls back.

**The user's words:** chose learning and the personal dictionary as the next roadmap item.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The FFI holds the learned set; the shell reads and writes `~/Library/Application Support/Rustkey/learned_words.txt` | The engine reading the file | The engine must stay free of filesystem access (constitution § I); the FFI already decides pass/replace |
| A word is learned when its Escape replacement is issued | Learning every restored word at word end | The user's Escape is the explicit signal prd.md §6.1 mechanism 2 names; end-of-word restores are the list's job |
| The learned set is checked before the embedded list and the syllable rule at word end, by the typed keys | Adding learned words to the embedded list | The file changes at runtime; a runtime set keeps the build-time list pure, and learned words override |
| Settings shows the count and clears the file and the FFI set | A full dictionary editor | The request defers manual add/edit; a visible count and clear gives the user control over the one data file this app writes |
| `LearnedWords` and the learning rule live in `AppState.swift`, wired through the tap's Escape path | New files and a store passed through every layer | One state file keeps the shipped test commands compiling; the tap only needs an `onEscape` closure |
| The file is written atomically with one word per line | Appending without a rewrite | The set is small; an atomic rewrite cannot leave a half-written file |

**Bug:** not a bug.

**Proposals not asked for:** none. Manual add/edit/remove of dictionary words, per-word undo, and exporting the list are out of scope.

**Privacy:** this is the first change that stores typed text. Constitution § III allows words learned from the user, stored locally; the README's claim changes from "never stores typed text" to "stores only the words you Escape-roll back, locally, never sent, clearable in Settings".

## Acceptance criteria

- **AC-001** prd.md §6.1 mechanism 2, §6.4: Given a word is added to the FFI's learned set, when the user ends that word, then the typed keys are restored instead of the Telex rendering; clearing the set removes that effect.
- **AC-002** constitution § III: Given a word is learned by the app, then it is written under the Rustkey Application Support directory and a new `AppState` on the same directory loads it (count and engine).
- **AC-003** prd.md §6.1: Given a key event, then only an Escape replacement is learned; pass-through keys and other keys are not.
- **AC-004** prd.md §7.4: Given learned words, then Settings shows their count and a Clear action removes them (from the file and the engine).
- **AC-005** prd.md §6.1 manual: Given the built app, typing an English word that stays mangled, pressing Escape, and typing it again leaves it English; Settings counts it and Clear removes it.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/ffi/tests/ffi.rs` › `learned_words_restore_at_word_end` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi learned_words` |
| AC-002 | `macos/Tests/LearnedWordsTests.swift` › `persistenceFailures` | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources $test_support macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o /tmp/rustkey-learned-tests && /tmp/rustkey-learned-tests` |
| AC-003 | `macos/Tests/LearnedWordsTests.swift` › `learningRuleFailures` | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources $test_support macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o /tmp/rustkey-learned-tests && /tmp/rustkey-learned-tests` |
| AC-004 | manual | no harness draws the Settings window: `make app`, open Settings and look at the learned-words section |
| AC-005 | manual | needs a GUI and Accessibility: type an unlisted English word, Escape, retype, and open Settings |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's privacy paragraph now names the learned file and the in-memory set; the design system's learned-words row; the constitution's § III amended
- [x] The change's record links the PRD section it implements — AC-001/AC-003 cite prd.md §6.1 mechanism 2 and §6.4; AC-002 cites constitution § III; AC-004/AC-005 cite §7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the rebuilt app was relaunched; `sees` → Escape → `sees ` stayed English, Settings showed the count, and Clear emptied it (user-confirmed)

## Must never break

- Escape still restores the exact raw keys; learning never changes what Escape itself types.
- A learned word affects only itself: Vietnamese typing, auto-restore and abbreviations are unchanged for every other word.
- Secure Input still passes every key and learns nothing.
- The learned file holds only the words Escape-rolled back, is local, and is never sent anywhere; Clear removes it.
- The key-decision path stays under 1 ms; the learned check is a linear scan of a small set at word end.

## Failure modes

- The Application Support directory is missing or unwritable → learning is a no-op for the session; no crash, no error dialog.
- The file holds a blank or duplicate line → blanks are ignored, duplicates collapse.
- A word the user did not intend is learned → Clear in Settings removes the whole set.
- A learned word is later typed as Vietnamese → it is restored as English; that is the user's earlier explicit choice, and Escape still overrides for that word.

## Out of scope

- Manual add/edit/remove of individual dictionary words, exporting, and per-word undo.
- Learning at word end rather than only on Escape.
- Encrypting the learned file (it is local and human-readable by design).

## Review

- **Recommended and chosen:** security, code and UI, because `Risk: high` (the change stores typed words), `## Public Surface` is not none (`vietkey_add_learned_word`, `vietkey_clear_learned_words`, the learned file) and L always runs code, and the diff touches `areas.ui`; chosen by the trigger list (L).
- **Verdicts:** security r1 → `.sdlc/.work/findings/2026-12-04-l-learned-words/security-r1.md` → PASS (SEC-1 medium, SEC-2–SEC-4 lows, SEC-5/SEC-6 fix-in-passing); code-reviewer r1 → `code-reviewer-r1.md` → FAIL (CR-1 high; CR-2–CR-8; CR-9/CR-10); r2 → `code-reviewer-r2.md` → PASS (M1/M2 mediums fixed; lows; L1/L4 noted). ui-reviewer r1 → `ui-reviewer-r1.md` → PASS (U-1/U-2 mediums, U-3/U-4 lows fixed).
- **Fixed:** CR-1/SEC-1 a write failure is now a true no-op (the set, the engine and the count commit only after the file is saved) and Clear empties the file atomically, reporting failure when it cannot persist (both tested); CR-2 the real Application Support path is asserted; CR-3 the FFI validates null, empty, whitespace, invalid UTF-8 and duplicates; CR-4 the missing-directory, blank/duplicate-line and unwritable-path cases are tested; CR-5 a 1,000-word learned scan is measured per word under the 1 ms budget, on a locked FFI state; CR-6 loaded lines are trimmed and control characters dropped; CR-9/SEC-5 the README names the in-memory learned set and the constitution § III bullet 2 was amended (v1.2.0) to allow it; CR-10/UI the count reads "1 word learned"/"N words learned", a footer states local storage and Clear, and Clear has an accessibility label; SEC-3 the directory is 0700 and the file 0600 after the atomic write; SEC-6 the Escape-path write stays synchronous and bounded (ticketed for very large lists).
- **Tickets:** SEC-2 the learned set and file are unbounded (a cap/eviction policy is a later change); CR-7 a learned word is restored only when Space or Enter ends it (consistent with auto-restore; punctuation ends the word without it); SEC-6 defer/measure the Escape-path write if lists grow large; L4 the test-lock hash is the intended first-red hash, covered by the recorded `test-change` deviations and `red --at b162926`.
- **Drift and manual checks:** the Deviations list the `test-change` entries (`ffi.rs` twice, `LearnedWordsTests.swift` twice), `rust/ffi/tests/performance.rs` (the learned budget test), and the state lock's first-hash design. AC-004/AC-005 are manual: after relaunching the rebuilt app, `sees` → Escape → `sees ` stayed English, Settings showed the count and Clear emptied it (user-confirmed).
- **Security:** the security review ran on the diff; SEC-1 fixed, SEC-2 ticketed, SEC-3/SEC-4 fixed, SEC-5 fixed in the README and by the constitution § III amendment. Dependency audit: both crates have no third-party dependencies, so there is nothing to audit.
- **Lessons filed:** [recurring defects](../recurring-defects.md) — a file-backed store that swallows write errors; the constitution's § III amendment (learned words may be held in RAM) is recorded here and in the amended file.

