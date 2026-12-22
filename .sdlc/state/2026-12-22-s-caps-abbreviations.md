# 2026-12-22-s-caps-abbreviations
Status: done
Process: 3
Track: S   (footprint: 6 files)
Risk: low
Top model: opus
Base: eba8906
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: eba8906 tree 988dfcb4d77c2202e19079eca075c046d8051551
Current: Stage 4 – Ship

## Tasks
1. **Failing corpus tests** — AC-001 AC-002
   - Files: `rust/engine/tests/caps_abbreviations.rs`, `rust/engine/tests/corpus/caps_abbreviations.tsv`
2. **Word end keeps a capital stroke abbreviation** — AC-001 AC-002
   - Files: `rust/engine/src/buffer.rs`
3. **Docs and the known limitation** — AC-001 AC-002
   - Files: `README.md`, `CHANGELOG.md`, `rust/engine/tests/corpus/known_limitations.tsv`

## Public Surface
- none

## Gate log
- 2026-12-22 Stage 1: pass
- 2026-12-22 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-22 rust/engine/src/telex/vni.rs What: VNI's 9 also strokes a d just before it when the word doesn't start with d. Why: VNI stroked only a leading d, so HD9ND never showed HĐND and AC-002 couldn't hold. Effect: a non-initial d9 shows đ while typing; a word that isn't an abbreviation still ends as its keys (ad9).

## Open questions
-
