# 2026-12-04-m-permission-alert
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-permission-alert.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 5 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: ef662ad
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: ef662ad tree 2c1a8a18e08931b464cdc044326ad0f6c511c81d
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- main.swift calls report() then NSApp.terminate on both failures; replace with an NSAlert built from PermissionNotice, activating the accessory app first so the alert comes to the front
- PermissionNotice belongs beside SecureInputNotice in MenuContent.swift so MenuTests can compile it without AppKit windows

## Tasks
1. **Permission notice and alert** — AC-001 AC-002 AC-003
   - Files: `macos/Sources/App/MenuContent.swift`, `macos/Sources/App/main.swift`
2. **Tests and docs** — AC-001 AC-002 AC-003
   - Files: `macos/Tests/MenuTests.swift`, `docs/sdlc/design-system.md`, `README.md`

## Public Surface
- none

## Test lock
- `macos/Tests/MenuTests.swift` sha256:9e36179ab0ddf6048cd796325354026925beadf622f4fca16e7c8e9f6ef2abf4

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
-

## Open questions
-
