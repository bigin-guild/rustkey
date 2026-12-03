# 2026-12-03-l-ffi-event-tap
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-03-l-ffi-event-tap.md   (this feature's record for people)
Track: L   (sized up because: a new C-ABI bridge plus a new Swift app and build path; footprint: 15 files)
Risk: low   (local event tap and in-memory engine; no auth, payments, secrets, PII, migration or breaking public API)
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-03
Base: a2ae936
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: a2ae936 tree 7ec7ae8b4a48ab398b213178a5f931ebb8f6f745
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- Engine API: Engine::new(ToneStyle), press(Key)->String, Key::{Char,Backspace,Escape,Space,Enter} — rust/engine/src/lib.rs:20 and rust/engine/src/buffer.rs:15
- Space/Enter return an empty word and clear; Escape returns the raw keys and clears — rust/engine/src/buffer.rs:31
- The C result's text pointer is valid only until the next FFI call; Swift must copy it immediately
- No xcodebuild here (Command Line Tools only); build the bundle with swiftc and ad-hoc codesign, so Accessibility may reset per rebuild
- Edition 2024: extern symbols need #[unsafe(no_mangle)]

## Tasks
1. **FFI crate, keycode mapping and C header** — AC-001 AC-002 AC-003 AC-004 AC-005 AC-006 AC-007
   - Files: `rust/ffi/Cargo.toml`, `rust/ffi/src/lib.rs`, `rust/ffi/src/keycode.rs`, `rust/ffi/tests/ffi.rs`, `macos/Sources/Bridge/vietkey.h`, `rust/Cargo.toml`
2. **Minimal event tap app and text injection** — AC-006 AC-009
   - Files: `macos/Sources/App/main.swift`, `macos/Sources/Input/EventTapManager.swift`, `macos/Sources/Input/KeyProcessor.swift`, `macos/Sources/Input/TextInjector.swift`, `macos/Info.plist`
3. **Build path and privacy docs** — AC-008 AC-009
   - Files: `Makefile`, `scripts/build.sh`, `README.md`, `.sdlc/config.json`

## Public Surface
- export `vietkey_init` — AC-001
- export `vietkey_process_key` — AC-001
- export `vietkey_reset` — AC-004
- export `vietkey_result` — AC-001
- export `vietkey_action` — AC-001
- command `make app` — AC-008

## Test lock
- `rust/ffi/tests/ffi.rs` sha256:b3e2fb48b6a17299c04f63cfa07f5522ab9f735dcea654684c87fa2d3346164e

## Gate log
- 2026-12-03 Stage 1: pass — plan self-approved (L): every request item maps to an AC and back; no open questions; each decision settled by prd.md §4/§7/§9/§11, §3, the constitution and the available toolchain; nothing beyond the roadmap's Week 3, nothing irreversible
- 2026-12-03 Stage 2: pass
- 2026-12-03 review: ran code, ui (public surface and L, areas.ui), self-chosen: L
- 2026-12-03 Stage 2: pass
- 2026-12-03 Stage 3: pass

## Deviations
- 2026-12-03 build rust/Cargo.lock What: the workspace lock gained the rustkey-ffi member and its path dependency. Why: Cargo must resolve the new crate from the committed lock. Effect: no behaviour change; the lock matches Cargo.toml.
- 2026-12-03 build .github/workflows/sdlc-verify.yml What: regenerated the workflow from config with scaffold.py render after adding the ffi package. Why: CI must run the new crate's commands exactly as local verify does. Effect: ffi install/lint/typecheck/build/test steps, generated rather than hand-edited.
- 2026-12-03 build .gitignore What: added /Rustkey.app/. Why: make app writes the bundle at the repo root and it must not be committed. Effect: the built app is ignored; no source change.
- 2026-12-03 review fix rust/ffi/tests/escape.rs What: added Escape and word-boundary tests. Why: review H2 and M2; Escape with nothing to restore and a consumed key that changed nothing were untested. Effect: both behaviours are pinned by tests.
- 2026-12-03 review fix rust/ffi/tests/performance.rs What: added a timed test of 100k vietkey_process_key calls. Why: review L1 and constitution § IV; the engine's timing did not include the FFI wrapper. Effect: the wrapper's per-key budget is measured under 1 ms.

## Open questions
-
