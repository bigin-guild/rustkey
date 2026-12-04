# 2026-12-04-m-globe-shortcut
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-globe-shortcut.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 11 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: ec3ef91
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: ec3ef91 tree e909a3848a473021a50dea0c68e89b5364c3ad2d
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Tap callback: macos/Sources/Input/EventTapManager.swift:392 handles keyDown only; its mask (line 294) needs flagsChanged added
- Globe is keycode 63 (kVK_Function) in flagsChanged; arrows and F-keys also carry maskSecondaryFn on keyDown, so a lone tap is press, release, nothing between

## Tasks
1. **Globe tap detection and Option+Z enable flag** — AC-001 AC-002
   - Files: `macos/Sources/System/ModeShortcut.swift`
2. **Shortcut settings persisted in AppState** — AC-003
   - Files: `macos/Sources/System/AppState.swift`
3. **Menu hint and Settings toggles with the Globe note** — AC-004 AC-005
   - Files: `macos/Sources/App/MenuContent.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Sources/App/SettingsView.swift`
4. **Wire the tap to the settings and Globe** — AC-001 AC-002 AC-006
   - Files: `macos/Sources/Input/EventTapManager.swift`, `macos/Sources/App/main.swift`
5. **Tests and test runners** — AC-001 AC-002 AC-003 AC-004 AC-005
   - Files: `macos/Tests/GlobeShortcutTests.swift`, `scripts/test-globe.sh`, `scripts/test-shell.sh`
6. **Docs** — AC-006
   - Files: `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- config `rustkey.shortcut.optionZ` — AC-003
- config `rustkey.shortcut.globe` — AC-003

## Test lock
- `macos/Tests/GlobeShortcutTests.swift` sha256:c192bf9dc4eebe612648c8fb7a0c3002c573a6d0c3c649522e3c57f3d7cba896

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran code, ui (Public Surface not none; areas.ui touched), not asked: low risk
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 macos/Tests/GlobeChordTests.swift What: new test file for review round 1 fixes (system-defined and mouse events, reset, hold window, Secure Input at press), run from scripts/test-globe.sh. Why: review findings F1-F4 are fixed test first. Effect: none on the plan's tasks.

## Open questions
-
