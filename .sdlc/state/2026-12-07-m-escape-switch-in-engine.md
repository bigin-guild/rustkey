# 2026-12-07-m-escape-switch-in-engine
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-07-m-escape-switch-in-engine.md   (this feature's record for people)
Track: M   (sized up because: 7 files across the FFI and the macOS shell; footprint: 9 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-07
Base: 9450190
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 9450190 tree d8ea369d8fe1a0c968fbe8997487ffc5c985ac02
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline, one part

## Handoff
- The Swift shortcut is KeyProcessor.swift:26; the FFI's modifier, Secure Input and English branches are in vietkey_process_key before the key match (rust/ffi/src/lib.rs ~502); plain Escape is the Key::Escape arm

## Tasks
1. **Escape switch as an engine setting** — AC-001 AC-002
   - Files: `rust/ffi/src/lib.rs`, `rust/ffi/tests/escape_switch.rs`, `macos/Sources/Bridge/vietkey.h`
2. **Shell: AppState sets it; KeyProcessor, EventTapManager and main lose the closure** — AC-003
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/Input/KeyProcessor.swift`, `macos/Sources/Input/EventTapManager.swift`, `macos/Sources/App/main.swift`, `macos/Tests/KeyProcessorTests.swift`, `macos/Tests/LearnedWordsTests.swift`
3. **Todo and changelog** — AC-002
   - Files: `docs/sdlc/todo.md`, `CHANGELOG.md`

## Public Surface
- export `vietkey_set_escape_restores` — AC-003

## Test lock
- `macos/Tests/LearnedWordsTests.swift` sha256:bb7b7af7147d9f2ff5bf6c3b8f505c6b1ff72eef911073140f71729f187e30f7
- `rust/ffi/tests/escape_switch.rs` sha256:023ef6f9a86574e14e3f7372a01de6e27dd922bfebb2843f173cb641de43b057

## Gate log
- 2026-12-07 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-07 Stage 2: pass
- 2026-12-07 review: ran code, ui (Public Surface: export vietkey_set_escape_restores; diff touches areas.ui macos/Sources), not asked: low risk
- 2026-12-07 Stage 2: pass
- 2026-12-07 Stage 3: pass

## Deviations
- 2026-12-07 test-change rust/ffi/tests/escape_switch.rs What: reads a null vietkey_escaped_keys() as no keys. Why: it returns null when no Escape gave keys back, and the test dereferenced it (SIGSEGV).

## Open questions
-
