# 2026-12-11-m-idle-wakeups
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-11-m-idle-wakeups.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 6 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-11
Base: bd5dbf1
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: bd5dbf1 tree b8664ead701d29d3d6ceae09413cbc46d4511759
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- tap disabled events are already re-enabled in EventTapManager.handle (EventTapManager.swift:158)

## Tasks
1. **Watchdog onTick and tolerance** — AC-001 AC-002
   - Files: `macos/Sources/Input/TapWatchdog.swift`, `macos/Tests/TapWatchdogTests.swift`
2. **Wire the mark refresh to the watchdog, drop MenuBar's timer** — AC-002 AC-003
   - Files: `macos/Sources/Input/EventTapManager.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Sources/App/main.swift`
3. **Record and todo** — AC-003
   - Files: `docs/sdlc/todo.md`, `CHANGELOG.md`

## Public Surface
- none

## Test lock
- `macos/Tests/MenuIconTests.swift` sha256:22c68540e96ce639fade1ef23b8c5b1a89531c7db3db800cf5b32506ec028080
- `macos/Tests/TapWatchdogTests.swift` sha256:e48cf598f35b175731aaab3f68e6e263a28e6bdd5de747e41e586e421f0e600d

## Gate log
- 2026-12-11 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-11 AC-003 measured: 60 s idle after 10 s settle, bench/sample/rusage.c: 0.5.4 155 wakeups (29 pkg idle + 126 interrupt), branch build 75 (14 + 61); CPU 15.6 vs 15.8 ms
- 2026-12-11 Stage 2: pass
- 2026-12-11 review: ran ui-review (UI: diff touches areas.ui), not asked: low risk
- 2026-12-11 Stage 3: fail — UI review r1 FAIL: U1 high (refresh while the menu is open drops the Secure Input reading); L1 comment
- 2026-12-11 Stage 2: pass
- 2026-12-11 Stage 3: pass

## Deviations
- 2026-12-11 docs/sdlc/changes/2026-12-11-m-idle-wakeups.md What: AC-004 and a decision added. Why: UI review r1 U1 (high): the shared timer runs while the menu is open. Effect: TypingBlockMonitor pauses its refresh while the menu is open; MenuIconTests and StatusMark.swift change.
- 2026-12-11 macos/Sources/App/StatusMark.swift macos/Tests/MenuIconTests.swift What: TypingBlockMonitor.menuOpened/menuClosed; refresh skipped while the menu is open. Why: UI review r1 U1. Effect: AC-004.

## Open questions
-
