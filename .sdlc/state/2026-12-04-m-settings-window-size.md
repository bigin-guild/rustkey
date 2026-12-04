# 2026-12-04-m-settings-window-size
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-settings-window-size.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 4 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 97f5ec1
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 97f5ec1 tree e417806821b3e0978db6612b848416cc0fcdf0a8
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- NSWindow(contentViewController:) does not adopt the SwiftUI view's fitting size — macos/Sources/App/SettingsView.swift:47
- The test builds NSApplication.shared and the window offscreen; no run loop or on-screen window is needed — macos/Tests/SettingsWindowTests.swift:1
- scripts/test-shell.sh compiles SettingsView with AppKit/SwiftUI and links librustkey_ffi

## Tasks
1. **Size the Settings window** — AC-001 AC-002
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Tests/SettingsWindowTests.swift`, `scripts/test-shell.sh`
2. **Docs** — AC-002
   - Files: `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/SettingsWindowTests.swift` sha256:eb8b4152e9926d11f987b45e79ad17f6c9468f49071527e447c22ccb6aae3fae

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
-

## Open questions
-
