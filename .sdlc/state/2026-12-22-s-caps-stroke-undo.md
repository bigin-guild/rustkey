# 2026-12-22-s-caps-stroke-undo
Status: done
Process: 3
Track: S   (footprint: 5 files)
Risk: low
Top model: opus
Base: 53d9c1c
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 53d9c1c tree 222e59004e8fa3ad2911fb78e655e1949b1b568b
Current: Stage 4 – Ship

## Tasks
1. **Failing corpus rows** — AC-001
   - Files: `rust/engine/tests/caps_abbreviations.rs`, `rust/engine/tests/corpus/caps_abbreviations.tsv`
2. **Word end reads a run of three D as DD** — AC-001
   - Files: `rust/engine/src/buffer.rs`
3. **Docs** — AC-001
   - Files: `README.md`, `CHANGELOG.md`

## Public Surface
- none

## Gate log
- 2026-12-22 Stage 1: pass
- 2026-12-22 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-22 rust/engine/tests/corpus/stroke_cases.tsv rust/engine/tests/corpus/circumflex_cases.tsv rust/engine/tests/corpus/undo_english.tsv knowledge/gotchas/telex-undo-vs-double-letters.md What: scope widened from capital abbreviations to every word: a third a, e, o or d always goes; rows dddi, aaa, eee, baaack now end as the screen shows. Why: the user's message during the build (apply to every case). Effect: reverses the earlier rule that kept all three keys unless the shorter spelling was English.

## Open questions
-
