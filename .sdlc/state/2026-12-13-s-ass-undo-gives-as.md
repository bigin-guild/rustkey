# 2026-12-13-s-ass-undo-gives-as
Status: done
Process: 3
Track: S   (footprint: 3 files)
Risk: low
Top model: opus
Base: cfa0dc8
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: cfa0dc8 tree c8be9795150bab70e8bdd177a5e62964d338049e
Current: Stage 4 – Ship

## Tasks
1. **Drop ass from the common English list** — AC-001
   - Files: `rust/engine/data/english_common_10k.txt`, `rust/engine/tests/corpus/english_common_words.tsv`, `rust/engine/tests/double_letters_corpus.rs`

## Public Surface
- none

## Gate log
- 2026-12-13 Stage 1: pass
- 2026-12-13 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-13 rust/engine/data/english_words.txt What: off dropped from it and the common list, test renamed undoing_the_tone_on_as_or_of_gives_it Why: user asked to add of after the PR opened Effect: off ends as of, offf as off

## Open questions
-
