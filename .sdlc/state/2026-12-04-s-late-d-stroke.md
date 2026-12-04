# 2026-12-04-s-late-d-stroke
Status: done
Process: 3
Track: S   (footprint: 5 files)
Risk: low
Top model: opus
Base: 4be5893
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 4be5893 tree 79df0f16636b95a6ee3efd5ec40eec517c2d710e
Current: Stage 4 – Ship

## Tasks
1. **Late d strokes the initial** — AC-001
   - Files: `rust/engine/src/telex.rs`
2. **Corpus and test** — AC-001
   - Files: `rust/engine/tests/stroke_corpus.rs`, `rust/engine/tests/corpus/stroke_cases.tsv`
3. **Docs** — AC-001
   - Files: `README.md`

## Public Surface
- none

## Gate log
- 2026-12-04 Stage 1: pass
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-04 rust/engine/data/english_words.txt, rust/engine/src/auto_restore.rs and rust/engine/tests/corpus/known_limitations.tsv What: did, dad, deed, deeds and defend added to the English list and the triage allow list, and their free-order Vietnamese spellings listed as known limitations. Why: the late-d stroke renders these top-10,000 English words as valid syllables (đi, đa, đê, đế, đền), and every_list_entry_is_triaged requires a decision. Effect: they end as typed; ddi, dda, ddee, ddees and ddeefn still give the Vietnamese words.

## Open questions
-
