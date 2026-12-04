# 2026-12-04-s-undo-keeps-screen
Status: done
Process: 3
Track: S   (footprint: 8 files)
Risk: low
Top model: opus
Base: 2a4454a
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 2a4454a tree cb985decd49874ee0cc4a318641b6a7fcc8878fe
Current: Stage 4 – Ship

## Tasks
1. **Keep the screen text after a cancelled tone** — AC-001
   - Files: `rust/engine/src/buffer.rs`, `rust/engine/src/auto_restore.rs`, `rust/engine/data/english_100k.txt`
2. **Corpus and tests** — AC-001
   - Files: `rust/engine/tests/undo_english_corpus.rs`, `rust/engine/tests/corpus/undo_english.tsv`, `rust/engine/tests/corpus/double_letters.tsv`, `rust/engine/tests/corpus/known_limitations.tsv`
3. **Docs and attribution** — AC-001
   - Files: `README.md`, `ATTRIBUTION.md`

## Public Surface
- none

## Gate log
- 2026-12-04 Stage 1: pass
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
-

## Open questions
-
