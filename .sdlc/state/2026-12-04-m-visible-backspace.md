# 2026-12-04-m-visible-backspace
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-visible-backspace.md   (this feature's record for people)
Track: M   (sized up because: a buffer-model change across engine and FFI; footprint: 7 files)
Risk: low   (engine buffer semantics only; no auth, payments, secrets, PII, migration or external API; the FFI result shape is unchanged)
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 66f0e35
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 66f0e35 tree 7f4237fbc392bc69ce98e27d2e0db682bd7c4dd8
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- Engine today: raw Vec<char>, press(Backspace) pops one key and re-renders via telex::render — rust/engine/src/buffer.rs
- Word holds letters + tone; tone target comes from tone::tone_index — rust/engine/src/telex.rs and tone.rs
- The FFI State keeps a raw mirror; replace it with engine.raw() for the Escape raw == shown check — rust/ffi/src/lib.rs
- Superseded expectations: engine tests/buffer.rs backspace_recomputes_the_word (việ then viê); ffi.rs ac_003 (hoaf -> REPLACE hoa); escape.rs escape_after_backspace_makes_raw_keys_match_passes_through
- Derived raw after an edit is canonical: each letter's keys in order plus the tone key; overridden tone keys are dropped after the first Backspace

## Tasks
1. **Visible-letter Backspace in the engine** — AC-001 AC-002 AC-003 AC-004
   - Files: `rust/engine/src/telex.rs`, `rust/engine/src/buffer.rs`
2. **Raw accessor and FFI pass/replace** — AC-005 AC-006
   - Files: `rust/engine/src/lib.rs`, `rust/ffi/src/lib.rs`
3. **New tests and superseded expectations** — AC-001 AC-002 AC-003 AC-004 AC-005 AC-006
   - Files: `rust/engine/tests/buffer.rs`, `rust/ffi/tests/ffi.rs`, `rust/ffi/tests/escape.rs`

## Public Surface
- export `Engine::raw` — AC-005

## Test lock
- `rust/engine/tests/buffer.rs` sha256:63bac7b144e712b7ab0f2bf02d394094cbf3959b8e88fcf5343617cafec3c29f
- `rust/ffi/tests/ffi.rs` sha256:b84276165da4b518581feac145ee946dfbd16bbb9189e5d62ea7c1db435bc3a2

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran code (public surface), not asked: low risk
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 rust/engine/src/tone.rs What: added Tone::key to map the tone back to s/f/r/x/j. Why: the engine's canonical raw keys need the tone key after an edit. Effect: one helper; the rendered output is unchanged.
- 2026-12-04 test-change rust/engine/tests/buffer.rs What: added the pending-tone and typed-key regression tests. Why: review R1-1/R1-2; both bugs needed a proving test. Effect: the locked buffer test file grows; no assertion was weakened.
- 2026-12-04 review fix rust/engine/tests/performance.rs What: added a bounded Backspace timing segment. Why: review R1-4; the key path gained Backspace work. Effect: no task named this file; the measurement now covers it.
- 2026-12-04 test-change rust/engine/tests/buffer.rs What: added the non-ASCII Backspace test. Why: review R2-1; byte-indexed raw keys panicked after a multi-byte char. Effect: the test proves the fix; no assertion was weakened.
- 2026-12-04 handoff wording What: the handoff described a derived canonical raw; the final fix records per-letter and tone key provenance and keeps every typed key minus the deleted ones. Why: review R2-3. Effect: no code change; the record now matches the implementation.
- 2026-12-04 tone.rs deviation correction What: the earlier tone.rs deviation is obsolete; Tone::key was not kept and tone.rs is unchanged from base. Why: the provenance model stores the tone key as Word.tone_key, a raw index. Effect: review FIP-2; no code change.

## Open questions
-
