# 2026-12-04-m-keyboard-layouts
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-keyboard-layouts.md   (this feature's record for people)
Track: M   (sized up because: FFI, shell key path, header, scripts, docs; footprint: 11 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: ac81662
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: ac81662 tree 9f21d37370b00d43f98dec2968c6c7d3633f2f1d
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- the tap and the layout-change notification both run on the main run loop: macos/Sources/Input/EventTapManager.swift:80

## Tasks
1. **FFI reads the layout's character** — AC-001 AC-002 AC-003 AC-004 AC-006
   - Files: `rust/ffi/src/lib.rs`, `rust/ffi/src/keycode.rs`, `rust/ffi/tests/layouts.rs`, `macos/Sources/Bridge/vietkey.h`
2. **Shell translates keycodes through the active layout** — AC-005
   - Files: `macos/Sources/Input/KeyLayout.swift`, `macos/Tests/KeyLayoutTests.swift`, `macos/Sources/Input/KeyProcessor.swift`, `macos/Sources/Input/EventTapManager.swift`, `scripts/build.sh`, `scripts/test-shell.sh`
3. **Docs** — AC-001
   - Files: `README.md`

## Public Surface
- export `vietkey_process_char` — AC-001

## Test lock
- `macos/Tests/KeyLayoutTests.swift` sha256:62af6d5cd8dad8c7417b6b9880561fd8fe42527b25d6b8f5115bf044140f3dd9
- `rust/ffi/tests/layouts.rs` sha256:9287a8cfd4c42be34b94d0c4f3ec2a1482f2c84fcbad37a9f2460d3dec30af6e

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran code, UI (Public Surface export; areas.ui), not asked: low risk
- 2026-12-04 Stage 3: fail — round 1: code FAIL (CR-1..5), UI FAIL (U-1, U-2); fixing
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass — round 2 PASS (code, UI); fixing in passing: CR2-1 test, L-1 Caps Lock, L-2/CR2-3 comments, L-3 timing, record decisions
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass — code r2 PASS, UI r2 PASS; in-passing fixes verified

## Deviations
- 2026-12-04 rust/ffi/tests/layouts_review.rs, macos/Tests/KeyLayoutReviewTests.swift What: tests and fixes for review round 1: keypad keys stay on the keycode path, word ends judged by the shifted character (a Shift table), untranslatable keys give U+FFFD instead of the US fallback, and the layout is re-read on every key (CurrentKeyLayout, 2.5 µs) instead of a distributed notification. Why: CR-1..5, U-1, U-2. Effect: KeyProcessor no longer observes notifications.

## Open questions
-
