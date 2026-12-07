# 2026-12-07-m-undo-keeps-english
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-07-m-undo-keeps-english.md   (this feature's record for people)
Track: M   (sized up because: engine behaviour across Telex and VNI, checked on 120k-word lists; footprint: 5 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-07
Base: f71fd2e
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: f71fd2e tree 04fa1ff8f5d6e6dbf23a793915b0d9d7c97e49e6
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline, one part

## Handoff
- Undo keys are recorded in Word::cancel_keys (rust/engine/src/telex.rs press_tone/press_doubling/press_w/press_quick/press_consonant, telex/vni.rs press_vni); the word-end choice is buffer.rs end_word_with. Measure with Gõ Nhanh's english_100k.txt and vietnamese_telex_pairs.txt: baseline 96,118/97,592 and 30,326/30,336

## Tasks
1. **Lock the word after an undo** — AC-001 AC-002 AC-003
   - Files: `rust/engine/src/telex.rs`, `rust/engine/src/telex/vni.rs`, `rust/engine/tests/undo_locks_word.rs`
2. **Todo, changelog and knowledge** — AC-001
   - Files: `docs/sdlc/todo.md`, `CHANGELOG.md`, `knowledge/gotchas/telex-undo-vs-double-letters.md`

## Public Surface
- none

## Test lock
- `rust/engine/tests/undo_locks_word.rs` sha256:f013fbb7ea2d241740aa39bc4d84936c43a1913e78729fdcabab700f8e01e7f4

## Gate log
- 2026-12-07 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-07 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-07 test-change rust/engine/tests/undo_locks_word.rs What: the d case is dddaf (shows ddaf), not ddddaf. Why: in ddddaf the third d undoes the stroke, so the fourth is a plain letter and the screen is dddaf; the row meant one undo of dd.
- 2026-12-07 test-change rust/engine/tests/undo_locks_word.rs What: only tone-key undos lock the word; the aaa and ddd rows go, and a check that ooo before a tone still types loanwords (booongs, sooocs) comes in. Why: locking after every undo broke 7 of Gõ Nhanh's Vietnamese pairs (boóng, choòng, soóc...); the user's examples were tone keys. Effect: both word lists are unchanged from the baseline.
- 2026-12-07 rust/engine/tests/buffer.rs, rust/engine/tests/corpus/undo_english.tsv, rust/engine/src/buffer.rs What: assts now shows asts (the later s is a letter), and befforr shows beforr; buffer.rs's comment cites minissforum instead. Why: the lock after ss and ff is the requested behaviour. Effect: Escape after Backspace still returns every typed key.

## Open questions
-
