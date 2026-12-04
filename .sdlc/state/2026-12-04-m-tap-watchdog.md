# 2026-12-04-m-tap-watchdog
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-tap-watchdog.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 6 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 5556490
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 5556490 tree 0b30b5bf5edee17514ff7f87118858c084d8900b
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- Tap, source and processor live in EventTapManager.swift; installTap() is the extracted creation path and start() still returns false when it fails
- Watchdog effects and the timer must stay on the main run loop; session notifications come from NSWorkspace.shared.notificationCenter (sessionDidResignActiveNotification, sessionDidBecomeActiveNotification)
- AXIsProcessTrusted() is checked before any re-enable, in the watchdog tick and in the tapDisabledBy* callback

## Tasks
1. **Watchdog and tap lifecycle** — AC-001 AC-002 AC-003 AC-004 AC-005 AC-006
   - Files: `macos/Sources/Input/TapWatchdog.swift`, `macos/Sources/Input/EventTapManager.swift`
2. **Unit tests and build wiring** — AC-001 AC-002 AC-003 AC-004 AC-005 AC-006
   - Files: `macos/Tests/TapWatchdogTests.swift`, `scripts/test-shell.sh`, `scripts/build.sh`
3. **Docs** — AC-007 AC-008
   - Files: `README.md`

## Public Surface
- none

## Test lock
- `macos/Tests/TapWatchdogTests.swift` sha256:42ef139ed34ae33bcf6846172538546b92f19cb5219a386fab8403843efaa2cf

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
-

## Open questions
-
