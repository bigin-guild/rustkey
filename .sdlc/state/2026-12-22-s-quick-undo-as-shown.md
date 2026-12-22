# 2026-12-22-s-quick-undo-as-shown
Status: done
Process: 3
Track: S   (footprint: 8 files)
Risk: low
Top model: opus
Base: 075c110
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 075c110 tree 1e2104a101f710600478d68cf5cb17fe6ad41440
Current: Stage 4 – Ship

## Tasks
1. **Failing corpus rows** — AC-001
   - Files: `rust/engine/tests/word_end_follows_screen.rs`, `rust/engine/tests/corpus/word_end_follows_screen.tsv`, `rust/engine/tests/corpus/quick_telex_cases.tsv`, `rust/engine/tests/corpus/quick_consonants_cases.tsv`
2. **Undone Quick keys end as shown** — AC-001
   - Files: `rust/engine/src/buffer.rs`
3. **Docs** — AC-001
   - Files: `README.md`, `CHANGELOG.md`, `knowledge/gotchas/telex-undo-vs-double-letters.md`

## Public Surface
- none

## Gate log
- 2026-12-22 Stage 1: pass
- 2026-12-22 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-22 docs/sdlc/changes/2026-12-22-s-word-end-follows-screen.md What: a run a fourth key marked again ends as shown unless its keys are on the 100k list; the earlier record's awww row and text corrected. Why: the word-list measurement showed coooongs (shown coống) ending as its keys. Effect: awww ends ăw again, as on main.

## Open questions
-
