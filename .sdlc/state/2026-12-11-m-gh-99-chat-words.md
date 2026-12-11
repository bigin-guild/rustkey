# 2026-12-11-m-gh-99-chat-words
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-11-m-gh-99-chat-words.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 7 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-11
Base: fb49243
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: fb49243 tree 33540b71dd324d552d69abe2b045f4a57112fa59
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: one engine change and its corpus

## Handoff
- word end: rust/engine/src/buffer.rs:113 end_word_with; check after abbreviations.expand, before is_english
- word lists load in auto_restore.rs:117 load_dictionary; keep the word-end path allocation-free (rust/bench engine_allocs)
- the FFI checks learned words before calling end_word_with (rust/ffi/src/lib.rs:700), so a learned word still wins

## Tasks
1. **Chat-word list and the word-end check** — AC-001 AC-002 AC-003 AC-004
   - Files: `rust/engine/data/chat_words.txt`, `rust/engine/src/auto_restore.rs`, `rust/engine/src/buffer.rs`, `rust/engine/tests/chat_words.rs`, `rust/engine/tests/corpus/chat_words.tsv`
2. **Docs** — AC-001
   - Files: `README.md`, `CHANGELOG.md`

## Public Surface
- none

## Test lock
- `rust/engine/tests/chat_words.rs` sha256:a7694714e6360490137371da61b603a4750bcff7962fcd016e3f48a4b05316e6

## Gate log
- 2026-12-11 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-11 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-11 Task 1 What: AC-003 (other words end as before) moved to Must never break, run by chat_words.rs › other_words_end_as_before; AC-004 renumbered AC-003. Why: a regression guard passes before the code, so it can't take a red step. Effect: three ACs.
- 2026-12-11 test-change rust/ffi/tests/learned_marked.rs, macos/Tests/LearnedWordsTests.swift What: the learned-marked-word tests use aar/ẩ instead of eer/ể as the word that restores until learned. Why: ể is now a built-in chat word, so eer no longer restores and their 'before learning' premise broke. Effect: same behaviour proven on a word no list keeps.

## Open questions
-
