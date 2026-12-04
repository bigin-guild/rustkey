# 2026-12-04-m-about-tab
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-about-tab.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 4 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 3304560
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 3304560 tree 9d738928a7e0e920cdb8bbe84f44cf0118908e41
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Tabs come from SettingsTab.allCases (macos/Sources/App/SettingsView.swift:4); a pane goes through .settingsPane() for width and fitting height
- Owner approved the app-icon exception (design-system.md Icons) on 2026-12-04

## Tasks
1. **About tab and AboutInfo** — AC-001 AC-002 AC-003 AC-004
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Tests/SettingsWindowTests.swift`
2. **Design system and README name the About tab** — AC-004
   - Files: `docs/sdlc/design-system.md`, `README.md`

## Public Surface
- none

## Test lock
- `macos/Tests/SettingsWindowTests.swift` sha256:cfc15436fedf7c3381c9094f8a9c984fedee2c3025612ebb56ea6dd995871f7a

## Gate log
- 2026-12-04 design-system.md: app icon exception added before the build, approved by the owner
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran ui-review (UI: diff touches areas.ui), not asked: low risk
- 2026-12-04 Stage 3: pass

## Deviations
-

## Open questions
-
