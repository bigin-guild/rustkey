# 2026-12-06-m-faster-engine
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-m-faster-engine.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 5 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: a3d4869
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: a3d4869 tree 67b91e3e7f528fa4c7692a26b236cc8cbec23309
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline, in this session

## Handoff
- profile: is_english scans 188 lines per word end (auto_restore.rs:88); is_valid_word runs up to 3x per word in buffer.rs end_word_with; ffi process clones shown and builds format! per key (rust/ffi/src/lib.rs:467-470)
- telex.rs is mid-change on 2026-12-06-m-quick-telex: don't touch it here

## Tasks
1. **Speed test** — AC-001 AC-002
   - Files: `rust/bench/tests/engine_speed.rs`
2. **English lookup and syllable checks without scans or allocations** — AC-001 AC-002
   - Files: `rust/engine/src/auto_restore.rs`, `rust/engine/src/buffer.rs`
3. **FFI passing-key test without clones** — AC-001 AC-002
   - Files: `rust/ffi/src/lib.rs`
4. **Results doc with the new engine numbers** — AC-001 AC-002
   - Files: `bench/results/2026-12-06-Mac16-10/engine.csv`, `docs/benchmarks.md`

## Public Surface
- none

## Test lock
- `rust/bench/tests/engine_speed.rs` sha256:a9b3c3e841547677d44362c3ed18f102d3864f21936506f29150156e86546c50

## PRs
- (workbench): https://github.com/bigin-io/rustkey/pull/31

## Gate log
- 2026-12-06 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-06 Stage 2: pass
- 2026-12-06 Stage 2: pass
- 2026-12-06 Stage 3: pass

## Deviations
- 2026-12-06 Engine::press_char Engine::reset (rust/engine/src/buffer.rs) What: two public methods added to Engine. Why: the FFI needs the rendered word without a copy per key, and a reset that keeps the buffers instead of a new Engine per word. Effect: additions only; press and with_method behave as before.
- 2026-12-06 bench/results/2026-12-06-Mac16-10/machine.json What: its commit names this branch. Why: the engine numbers were re-run on it. Effect: the results doc says which code was measured.
- 2026-12-06 docs/sdlc/todo.md What: the telex.rs allocations follow-up recorded. Why: out of scope here while quick-telex changes telex.rs. Effect: none on code.
- 2026-12-06 test-change rust/bench/tests/engine_speed.rs What: the two speed tests are skipped in a debug build and share a lock on the global FFI state. Why: review CR1-1, a plain cargo test from rust/ ran them in debug and in parallel. Effect: same bound, same timing; a workspace test run no longer fails on them.
- 2026-12-06 test-change rust/bench/tests/engine_speed.rs What: the median index uses div_ceil. Why: clippy -D warnings on the workspace refused the hand-written form. Effect: the same index.

## Open questions
-
