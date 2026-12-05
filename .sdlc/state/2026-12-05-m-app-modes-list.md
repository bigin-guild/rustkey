# 2026-12-05-m-app-modes-list
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-05-m-app-modes-list.md   (this feature's record for people)
Track: M   (sized up because: app state, Settings General and a sheet, tests, docs; footprint: 8 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-05
Base: d2aee6d
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: d2aee6d tree 6ba8a8b58e7566741dc84a0a693d545542ed8336
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
-

## Tasks
1. **AppState lists, changes and forgets remembered apps** — AC-001 AC-002 AC-003 AC-004 AC-005
   - Files: `macos/Sources/System/AppState.swift`, `macos/Tests/AppListTests.swift`, `scripts/test-app-list.sh`, `scripts/test-shell.sh`
2. **General's Remembered apps row and its sheet** — AC-001 AC-006
   - Files: `macos/Sources/App/SettingsView.swift`
3. **Docs** — AC-006
   - Files: `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/AppListTests.swift` sha256:5e5b070bbf3071a6ca95e89632f6676989ef191470eeb2a15cb2548a0c9e8ed6

## Gate log
- 2026-12-05 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-05 Stage 2: pass
- 2026-12-05 review: ran UI (areas.ui); code and security did not fire (no public surface), not asked: low risk. Hand check: sheet, General row and empty state rendered off-screen to PNG
- 2026-12-05 Stage 3: pass — UI r1 PASS; fixing in passing U1 Escape, U2 sheet window, U3 name cache, U7, U9, U10
- 2026-12-05 Stage 2: pass
- 2026-12-05 Stage 3: pass — UI r1 PASS; in-passing fixes verified

## Deviations
- 2026-12-05 test-change macos/Tests/AppListTests.swift What: the engine checks type aa instead of one v. Why: a single letter passes through in both modes, so the old check couldn't tell them apart.
- 2026-12-05 macos/Sources/App/SettingsView.swift What: the list opens as an AppKit sheet (beginSheet with an NSHostingController) instead of SwiftUI .sheet. Why: the Command Line Tools build has no SwiftUI macro plugin, so @State doesn't compile. Effect: same sheet, Done ends it.
- 2026-12-05 test-change macos/Tests/AppListTests.swift What: three cases (Escape closes the sheet, the sheet finds the Settings window with nothing key, names looked up once) and the test runs on the main actor. Why: UI review U1, U2, U3.

## Open questions
-
