# 2026-12-11-m-one-update-button
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-11-m-one-update-button.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 8 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-11
Base: 55e1139
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 55e1139 tree 8136bef1a2cd944fcefe455cd048c2f2ac59c213
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- route decided lazily in UpdateChecker.route (UpdateCheck.swift:136); Terminal launch was in HomebrewUpdateFooter.openTerminal (SettingsView.swift:1382)

## Tasks
1. **Route-aware Update in the checker, Terminal launcher out of the view** — AC-001 AC-002 AC-003 AC-004
   - Files: `macos/Sources/App/UpdateCheck.swift`, `macos/Sources/App/main.swift`, `macos/Tests/UpdateCheckTests.swift`
2. **Settings: one button, Download only as fallback, footer removed** — AC-001 AC-003 AC-004 AC-005
   - Files: `macos/Sources/App/SettingsView.swift`
3. **Docs and strings** — AC-006
   - Files: `README.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`, `macos/Resources/vi.lproj/Localizable.strings`

## Public Surface
- none

## Test lock
- `macos/Tests/UpdateCheckTests.swift` sha256:8a493f412a754581aabe23a8e2c30663fc037083e864e76ac270971e79c265ed

## Gate log
- 2026-12-11 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-11 Stage 2: pass
- 2026-12-11 review: ran ui-review (UI: diff touches areas.ui), not asked: low risk; make test-shell all pass and scripts/build.sh built the app
- 2026-12-11 Stage 3: fail — UI review r1 PASS with medium/low bugs in changed code: UI-1, UI-2, UI-4 fixed test first; UI-3, UI-5 docs
- 2026-12-11 Stage 2: pass
- 2026-12-11 Stage 3: pass

## Deviations
- 2026-12-11 test-change macos/Tests/UpdateCheckTests.swift What: asserts no double Terminal run while opening, no status re-publish after Terminal opens, and the quoted command in the failure message. Why: UI review r1 UI-1, UI-2, UI-4. Effect: stricter AC-001/AC-002 tests.
- 2026-12-11 docs/sdlc/todo.md What: todo for the website FAQ update answer. Why: UI review r1 UI-3; the site changes with the release. Effect: none on the app.

## Open questions
-
