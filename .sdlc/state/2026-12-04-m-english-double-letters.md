# 2026-12-04-m-english-double-letters
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-english-double-letters.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 10 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: e7d61cd
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: e7d61cd tree 78ef2a085ef8c4d573a7cf356bb85dd0cf6b9553
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Restore of an invalid syllable: rust/engine/src/buffer.rs end_word filters Word::cancel_keys(); keep raw keys, drop a cancel key only when the next raw key is the same character
- cancel_keys are raw indices pushed in rust/engine/src/telex.rs press_tone/press_doubling/press_w
- The user chose keeping typed keys over a 10k word list (AskUserQuestion, 2026-12-04)

## Tasks
1. **Keep typed keys at restore, collapse a triple** — AC-001 AC-002 AC-003
   - Files: `rust/engine/src/buffer.rs`
2. **Corpora and tests** — AC-001 AC-002 AC-003 AC-004 AC-005
   - Files: `rust/engine/tests/double_letters_corpus.rs`, `rust/engine/tests/corpus/double_letters.tsv`, `rust/engine/tests/corpus/english_common_words.tsv`, `rust/engine/tests/corpus/goviet_english_restore.tsv`, `rust/engine/tests/corpus/word_end_cases.tsv`, `rust/engine/tests/word_end_corpus.rs`, `rust/engine/tests/corpus/known_limitations.tsv`
3. **Docs and attribution** — AC-001
   - Files: `README.md`, `ATTRIBUTION.md`

## Public Surface
- none

## Test lock
- `rust/engine/tests/double_letters_corpus.rs` sha256:d252b37cd20aa94519d5019a16fb02ede862af7fd96cfa672d1ff1d6ce85a406

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M; undo rule chosen by the user
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-04 change file AC-003 What: the stop-final and Vietnamese guard moved from an AC to a must-never-break line. Why: it passed before the fix, so it can't be recorded red. Effect: the same rows stay tested as keep rows.
- 2026-12-04 test-change rust/engine/tests/double_letters_corpus.rs What: the AC-003 test renamed to stop_final_rule_and_vietnamese_unchanged, reading keep rows. Why: AC-003 became a must-never-break line. Effect: no assertion weakened.
- 2026-12-04 rust/engine/src/buffer.rs What: a cancel key is dropped only inside a run of three identical keys, not whenever the next key matches. Why: business undoes an earlier tone with an s followed by another s. Effect: AC-002 as written.
- 2026-12-04 test-change rust/engine/tests/corpus/double_letters.tsv What: rows relabelled AC-003 to keep; a script truncated the file, so it was rewritten and red rerun. Why: AC-003 became a must-never-break line. Effect: same rows.

## Open questions
-
