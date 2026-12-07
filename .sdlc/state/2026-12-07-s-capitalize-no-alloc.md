# 2026-12-07-s-capitalize-no-alloc
Status: done
Process: 3
Track: S   (footprint: 5 files)
Risk: low
Top model: opus
Base: f855736
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: f855736 tree e6b58f4a9448555f412812dc466e8b82fac39c65
Current: Stage 4 – Ship

## Tasks
1. **Capitalize into a kept buffer** — AC-001
   - Files: `rust/engine/src/sentence.rs`, `rust/ffi/src/lib.rs`, `rust/bench/tests/engine_allocs.rs`
2. **Todo and changelog** — AC-001
   - Files: `docs/sdlc/todo.md`, `CHANGELOG.md`

## Public Surface
- none

## Gate log
- 2026-12-07 Stage 3: pass

## Deviations
-

## Open questions
-
