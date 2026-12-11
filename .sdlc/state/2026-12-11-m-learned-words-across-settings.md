# 2026-12-11-m-learned-words-across-settings
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-11-m-learned-words-across-settings.md   (this feature's record for people)
Track: M   (sized up because: FFI export + header + Swift caller across rust and macos; footprint: 6 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-11
Base: d064bfe
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: d064bfe tree 6d234139bfaf8c7bee0fb3b7a3088c7d777d4c88
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- pattern to copy: State::render and keeps() in rust/ffi/src/lib.rs; LearnedWords.add/keep in AppState.swift

## Tasks
1. **FFI predicate vietkey_keys_type** — AC-001
   - Files: `rust/ffi/src/lib.rs`, `macos/Sources/Bridge/vietkey.h`, `rust/ffi/tests/learned_marked_review.rs`
2. **Add and Keep as use it** — AC-002 AC-003
   - Files: `macos/Sources/System/AppState.swift`, `macos/Tests/LearnedWordsTests.swift`
3. **Docs** — AC-002
   - Files: `CHANGELOG.md`, `docs/sdlc/todo.md`

## Public Surface
- export `vietkey_keys_type` — AC-001

## Test lock
- `macos/Tests/LearnedWordsTests.swift` sha256:142ace1156b571e4b038e62ac05512ad98d7edb8a992114369d921f968a65387
- `rust/ffi/tests/learned_marked_review.rs` sha256:264d57e253d1cdccf20c730ab57a9eb8efc5e20d639b454fb34ded60bdbfca0f

## Gate log
- 2026-12-11 Stage 2: pass
- 2026-12-11 Stage 3: pass — code review r1 PASS; fixing L-1, F-1 and probing M-1 in passing
- 2026-12-11 Stage 2: pass
- 2026-12-11 Stage 3: pass

## Deviations
- 2026-12-11 test-change rust/ffi/tests/learned_marked_review.rs What: the AC-001 test had a syntax error (its red was a compile failure) and an assertion that abc does not type abc; fixed to parenthesise the call and assert abc never types ábc. Why: the first red failed for the wrong reason. Effect: red re-recorded at the base commit.
- 2026-12-11 rust/ffi/src/lib.rs rust/ffi/tests/performance.rs rust/ffi/tests/learned_marked_review.rs macos/Tests/LearnedWordsTests.swift What: the FFI caches the four renderings of the last key sequence (keyed by Quick settings); a timing test for 1,000 kept words; a Quick Telex test; a Swift case that Add rows leaves a kept ể; the let-else split. Why: code review r1 M-1 probe measured 4.35 ms on the Escape-learn path, L-1, F-1. Effect: 0.05 ms; must-never-break line 3 restated and a decision added.
- 2026-12-11 test-change rust/ffi/tests/learned_marked_review.rs What: adds keys_type_follows_the_quick_telex_setting. Why: the cached renderings must be redone when Quick Telex changes (code review r1 M-1 fix).
- 2026-12-11 test-change macos/Tests/LearnedWordsTests.swift What: acrossSettingsFailures also expects Add rows to leave a kept ể. Why: code review r1 L-1.
- 2026-12-11 test-change macos/Tests/LearnedWordsTests.swift What: the expected list order is the sorted one, [ể, rows]. Why: the L-1 expectation had the wrong order.

## Open questions
-
