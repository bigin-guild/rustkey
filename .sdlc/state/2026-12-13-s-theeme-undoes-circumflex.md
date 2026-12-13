# 2026-12-13-s-theeme-undoes-circumflex
Status: done
Process: 3
Track: S   (footprint: 2 files)
Risk: low
Top model: opus
Base: 8926334
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 8926334 tree 7e0f1414d846744d6ad382e83c908076c4c86a79
Current: Stage 4 – Ship

## Tasks
1. **Repeated vowel undoes a reached-back circumflex** — AC-001
   - Files: `rust/engine/src/telex.rs`, `rust/engine/tests/circumflex_corpus.rs`

## Public Surface
- none

## Gate log
- 2026-12-13 Stage 1: pass
- 2026-12-13 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-13 rust/engine/src/buffer.rs What: word end keeps the screen text when a repeat took a reached-back circumflex off and the typed keys are no English word. Why: the screen showed theme but the word end restored theeme. Effect: theeme ends as theme; English words like defenses still end as typed.
- 2026-12-13 rust/engine/tests/corpus/circumflex_cases.tsv What: AC-001 cases moved into UNDO corpus rows. Why: engine rule, each transform proved with a TSV corpus row. Effect: the test reads the rows.
- 2026-12-13 rust/engine/tests/corpus/known_limitations.tsv What: theme row names theeme as the way to type theme. Why: the limitation now has a Telex escape. Effect: docs only.

## Open questions
-
