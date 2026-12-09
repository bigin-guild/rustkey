# 2026-12-09-s-defer-shortcut-before-joiner
Status: done
Process: 3
Track: S   (footprint: 3 files)
Risk: low
Top model: opus
Base: 1a0feb5
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 1a0feb5 tree 887e7163b9bf1044442e120cbb150f6e4194fc20
Current: Stage 4 – Ship

## Tasks
1. **Defer a shortcut ended by a joining character** — AC-001 AC-002
   - Files: `rust/ffi/src/lib.rs`, `rust/ffi/src/keycode.rs`, `rust/ffi/tests/abbreviations.rs`

## Public Surface
- none

## Gate log
- 2026-12-09 Stage 1: pass
- 2026-12-09 Stage 2: pass — no review: low risk, no UI, no public surface

## Deviations
- 2026-12-09 test-change rust/ffi/tests/punctuation.rs What: ac_003_abbreviation_expands_on_punctuation checks vn, expands at once and vn. waits. Why: it pinned vn. expanding at the period, the behaviour this change replaces. Effect: comma expansion still covered.

## Open questions
-
