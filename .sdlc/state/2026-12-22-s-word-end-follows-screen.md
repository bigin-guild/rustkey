# 2026-12-22-s-word-end-follows-screen
Status: done
Process: 3
Track: S   (footprint: 8 files)
Risk: low
Top model: opus
Base: 359d7fd
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 359d7fd tree 3ed2e1ba66168fd17752880fd44080a7c480de40
Current: Stage 4 – Ship

## Tasks
1. **Failing corpus tests** — AC-001 AC-002 AC-003
   - Files: `rust/engine/tests/word_end_follows_screen.rs`, `rust/engine/tests/corpus/word_end_follows_screen.tsv`, `rust/engine/tests/corpus/caps_abbreviations.tsv`
2. **Word end: one undo rule and the abbreviation read from letters** — AC-001 AC-002 AC-003
   - Files: `rust/engine/src/buffer.rs`
3. **Docs and the lifted limitation** — AC-003
   - Files: `README.md`, `CHANGELOG.md`, `rust/engine/tests/corpus/known_limitations.tsv`, `knowledge/gotchas/telex-undo-vs-double-letters.md`

## Public Surface
- none

## Gate log
- 2026-12-22 Stage 1: pass
- 2026-12-22 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-22 Quick pairs What: a Quick key pressed again still ends as its keys; only the w undo changed. Why: quick_telex_cases.tsv and quick_consonants_cases.tsv pin ccc, tttooi and ww to end as keys, and the tests rule forbids weakening them without the owner. Effect: the review's item 1 is done for w only.

## Open questions
-
