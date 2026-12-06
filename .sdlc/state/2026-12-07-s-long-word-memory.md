# 2026-12-07-s-long-word-memory
Status: done
Process: 3
Track: S   (footprint: 4 files)
Risk: low
Top model: opus
Base: 362507b
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 362507b tree fc565f3a78a565e503427367c421df062a6f7a08
Current: Stage 4 – Ship

## Tasks
1. **Shrink the word buffers where a word ends** — AC-001 AC-002
   - Files: `rust/engine/src/buffer.rs`, `rust/ffi/src/lib.rs`
2. **Todo and changelog** — AC-001
   - Files: `docs/sdlc/todo.md`, `CHANGELOG.md`

## Public Surface
- none

## Gate log
- 2026-12-07 Stage 1: pass
- 2026-12-07 Stage 3: pass

## Deviations
- 2026-12-07 What: the FFI test (AC-002) presses one more key after Space before it checks the buffers; the reply text is also shrunk at the start of each key. Why: Space restores a non-Vietnamese word's keys, so its reply is the whole word and must stay valid until the next call. Effect: the long word's memory goes back on the next key, not at Space.

## Open questions
-
