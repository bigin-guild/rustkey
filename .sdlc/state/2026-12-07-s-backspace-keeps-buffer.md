# 2026-12-07-s-backspace-keeps-buffer
Status: done
Process: 3
Track: S   (footprint: 4 files)
Risk: low
Top model: opus
Base: 5081369
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 5081369 tree 9917142cb36aa92d69edc04cccdfbb8fdf0d05aa
Current: Stage 4 – Ship

## Tasks
1. **Backspace keeps the shown buffer** — AC-001
   - Files: `rust/ffi/src/lib.rs`, `rust/bench/tests/engine_allocs.rs`
2. **Todo and changelog** — AC-001
   - Files: `docs/sdlc/todo.md`, `CHANGELOG.md`

## Public Surface
- none

## Gate log
- 2026-12-07 Stage 3: pass

## Deviations
- 2026-12-07 rust/bench/tests/engine_allocs.rs What: counts allocations per thread (thread_local Cell) instead of one global atomic. Why: other tests' harness threads allocate while one test measures; with a fourth test a test failed about one run in three. Effect: 10 of 10 runs pass, and the Backspace test still fails without the fix.

## Open questions
-
