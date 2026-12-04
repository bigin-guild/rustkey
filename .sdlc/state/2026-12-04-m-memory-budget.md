# 2026-12-04-m-memory-budget
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-memory-budget.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 5 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: d366f21
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: d366f21 tree 27756c1e177273629cba90ab080cbd8752cd611b
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Settings was built eagerly at macos/Sources/App/main.swift:37; measurements in the change file's Why
- Release on close runs async after willClose: AppKit still messages the window while it closes; keep a window that is visible again

## Tasks
1. **Settings built on open, released on close** — AC-001 AC-002 AC-003 AC-004
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Sources/App/main.swift`, `macos/Tests/SettingsWindowTests.swift`
2. **The 15 MB budget in the constitution and PRD** — AC-005
   - Files: `docs/sdlc/constitution.md`, `docs/sdlc/prd.md`

## Public Surface
- none

## Test lock
- `macos/Tests/SettingsWindowTests.swift` sha256:1275a80a6891b199d90fe31f4e59cc9c8c919a1bdb8efdcdc274a03e802fd12b

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 AC-004 measured: idle 13-14 MB after launch; 14 MB after the owner typed a paragraph in TextEdit (pid 59807); Settings open 33 MB, closed 32 MB (excluded)
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran ui-review (UI: diff touches areas.ui), not asked: low risk
- 2026-12-04 Stage 3: fail — ui-reviewer r1 PASS; fixing U1 U2 U4 U6 U7 in this change
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 test-change macos/Tests/SettingsWindowTests.swift What: adds a reopened window keeping its tab and place, a reopen during the release keeping the window, and waits for the release instead of a fixed 0.2 s. Why: ui-reviewer r1 U1, U2, U4.

## Open questions
-
