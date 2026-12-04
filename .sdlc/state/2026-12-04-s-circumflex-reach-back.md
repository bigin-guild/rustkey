# 2026-12-04-s-circumflex-reach-back
Status: done
Process: 3
Track: S   (footprint: 5 files)
Risk: low
Top model: opus
Base: 327d40c
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 327d40c tree 1506b3c52a2750997c2913ef4b9ed7570ca31450
Current: Stage 4 – Ship

## Tasks
1. **Circumflex reach-back in press_doubling** — AC-001
   - Files: `rust/engine/src/telex.rs`
2. **Corpus and test** — AC-001
   - Files: `rust/engine/tests/circumflex_corpus.rs`, `rust/engine/tests/corpus/circumflex_cases.tsv`
3. **Docs** — AC-001
   - Files: `README.md`

## Public Surface
- none

## Gate log
- 2026-12-04 Stage 1: pass
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-04 rust/engine/src/auto_restore.rs and rust/engine/data/english_words.txt What: 15 common English words added to the English list and the triage allow list (data, photo(s), piece(s), gene(s), genre, dense, tense, meters, metres, donor, refuse, papa, ghana, plus sense); theme removed. Why: the reach-back renders them as valid syllables and every_list_entry_is_triaged requires a decision. Effect: they end as typed; theme gives thêm.
- 2026-12-04 rust/engine/tests/corpus/known_limitations.tsv What: theme, congo, laura, maya, mama, honor and motors listed. Why: their reach-back renders a real Vietnamese word, which wins (constitution II and VI). Effect: Escape restores the English.

## Open questions
-
