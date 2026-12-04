# 2026-12-04-m-word-end-restore
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-word-end-restore.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 6 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 95158ef
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 95158ef tree c7546806ebc5b9331e9f2d26638f7bef632038cc
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- Word::press_tone (telex.rs) cancels a repeated tone key and pushes a literal letter; press_doubling and press_w cancel on the third key; each cancel index must be recorded and remapped on backspace like tone_key
- Engine::end_word (buffer.rs) decides the restore; the English list matches the raw keys, the validity check needs the tone
- auto_restore.rs every_list_entry_is_triaged calls is_valid_syllable; keep it compiling with the new tone argument

## Tasks
1. **Stop-final tone validity** — AC-001
   - Files: `rust/engine/src/auto_restore.rs`, `rust/engine/src/telex.rs`
2. **Drop undo keys from the restore** — AC-002
   - Files: `rust/engine/src/telex.rs`, `rust/engine/src/buffer.rs`, `rust/engine/src/auto_restore.rs`
3. **Corpus, tests and docs** — AC-001 AC-002
   - Files: `rust/engine/tests/word_end_corpus.rs`, `rust/engine/tests/corpus/word_end_cases.tsv`, `README.md`

## Public Surface
- none

## Test lock
- `rust/engine/tests/word_end_corpus.rs` sha256:cccb4898cc6bd26be0b4dd42202a56a8ceb37a0a7fda891df04748ae33be1e14

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
-

## Open questions
-
