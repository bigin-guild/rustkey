# 2026-12-04-m-uppercase-typing
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-uppercase-typing.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 9 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 49664d8
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 49664d8 tree 2d4dc5999f4638c56255e3ce9480a868d1c55eb7
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- Letter.base stays lowercase so is_vowel, tone_index and the syllable tables are untouched; add an upper flag and uppercase in render
- telex::Word::press matches on the lowercased key; literal letters keep the typed case
- FFI lib.rs:213 passes through on SHIFT and CAPS_LOCK; drop those two from the mask and uppercase the mapped letter when either is set
- auto_restore::is_english must compare case-insensitively; the restore returns raw as typed

## Tasks
1. **Case-aware Telex** — AC-001 AC-002
   - Files: `rust/engine/src/telex.rs`
2. **English restore keeps case** — AC-003
   - Files: `rust/engine/src/auto_restore.rs`
3. **Shift and Caps Lock in the C ABI** — AC-004
   - Files: `rust/ffi/src/lib.rs`
4. **Corpus, tests and docs** — AC-001 AC-002 AC-003 AC-004
   - Files: `rust/engine/tests/uppercase_corpus.rs`, `rust/engine/tests/corpus/uppercase_cases.tsv`, `rust/ffi/tests/uppercase.rs`, `README.md`

## Public Surface
- none

## Test lock
- `rust/engine/tests/uppercase_corpus.rs` sha256:8ea6699849ad9838bb326792e4f225a543e6364253138b0cdb586734b044d51d
- `rust/ffi/tests/uppercase.rs` sha256:cead685e5d00937ead4df2e2b32d2c0f9985758c13ac26ff2b82e4e811bca8a1

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-04 test-change rust/engine/tests/corpus/uppercase_cases.tsv What: AC-002 rows HaNooij and DdUwowngf replaced by Hoaf and Dduwowngf. Why: HaNooij is two syllables (correctly restored as typed) and DdUwowngf's capital U correctly renders ĐƯờng under the per-letter case decision; both rows were wrong, not the code. Effect: AC-002 tests single-syllable mixed case as intended.
- 2026-12-04 change.md What: the English-case criterion (old AC-003) became a must-never-break line with an unlocked regression test, and the C ABI criterion was renumbered AC-003 (the plan's tasks still say AC-004). Why: capitals are never transformed today, so that test passed before the code and could not be red. Effect: three ACs; the case of restored English words is guarded by english_words_keep_their_case.

## Open questions
-
