# 2026-12-04-l-learned-words
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-l-learned-words.md   (this feature's record for people)
Track: L   (sized up because: —; footprint: 12 files)
Risk: high   (stores the words the user Escape-rolls back (typed text) under Application Support; the README privacy claim changes)
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: b162926
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: b162926 tree 32eae1195a091da5cb3bd2c0a5c6d09d9f366959
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- The FFI checks the learned set before end_word, by the raw keys — rust/ffi/src/lib.rs:186
- KeyProcessor learns on an Escape replacement; EventTapManager forwards onEscapeWord — macos/Sources/Input/KeyProcessor.swift
- AppState owns LearnedWords (defined in AppState.swift) with an injectable directory; a nil directory means no file IO, so the shipped tests stay hermetic — macos/Sources/System/AppState.swift
- Settings reads state.learnedCount and calls state.clearLearnedWords() — macos/Sources/App/SettingsView.swift
- The README privacy claim changes: only Escape-rolled-back words are stored, locally, never sent, clearable in Settings

## Tasks
1. **FFI learned-word set** — AC-001
   - Files: `rust/ffi/src/lib.rs`, `macos/Sources/Bridge/vietkey.h`, `rust/ffi/tests/ffi.rs`
2. **Shell store and learning** — AC-002 AC-003
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/Input/KeyProcessor.swift`, `macos/Sources/Input/EventTapManager.swift`, `macos/Sources/App/main.swift`
3. **Settings count and clear** — AC-004 AC-005
   - Files: `macos/Sources/App/SettingsView.swift`
4. **Tests and docs** — AC-002 AC-003 AC-005
   - Files: `macos/Tests/LearnedWordsTests.swift`, `scripts/test-shell.sh`, `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- export `vietkey_add_learned_word` — AC-001
- export `vietkey_clear_learned_words` — AC-001
- config `learned_words.txt (Application Support/Rustkey)` — AC-002

## Test lock
- `macos/Tests/LearnedWordsTests.swift` sha256:52c2f0c6437bcd24d1c4b68ffe6edfb7e51b02dc862a61981723e76157040a71
- `rust/ffi/tests/ffi.rs` sha256:bca1fbe4be6c1cfa910412414b3aac26336a99c288eeb6cb04ce624e81b64dbd

## Gate log
- 2026-12-04 Stage 1: pass — plan self-approved (L): request maps to ACs; no open questions; decisions settled by the PRD and constitution III; the privacy change is disclosed and reversible (Clear), nothing else irreversible
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 test-change rust/ffi/tests/ffi.rs What: the unaffected-word block now ends its word with Space before the next case. Why: without the end, the buffer still held vieejt and the third case typed vieejtsees. Effect: the learned-word test is isolated correctly.
- 2026-12-04 test-change rust/ffi/tests/ffi.rs What: adds null, empty, whitespace, invalid-UTF-8 and duplicate learned-word cases. Why: the round-1 code review found the raw-pointer contract unproven. Effect: the FFI validates its inputs and suppresses duplicates.
- 2026-12-04 test-change macos/Tests/LearnedWordsTests.swift What: adds the default Application Support path, blank/duplicate load, missing-directory creation and unwritable-path no-op cases. Why: the round-1 reviews found the real path and the documented failure modes untested. Effect: the path and the no-op behaviour are pinned.
- 2026-12-04 rust/ffi/tests/performance.rs What: adds a learned-scan budget test with 1,000 learned words. Why: the round-1 review found the new word-end scan unmeasured (constitution IV). Effect: the learned path is measured under the budget.
- 2026-12-04 test-change macos/Tests/LearnedWordsTests.swift What: Clear now expects an emptied file rather than a removed one, and asserts that a Clear which cannot persist reports failure. Why: the round-2 review found Clear's durability unpinned and the empty-file design untested. Effect: both Clear outcomes are pinned.

## Open questions
-
