# 2026-12-04-m-settings-tabs
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-settings-tabs.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 4 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 797c616
Owner: tam.mai@bigin.vn
Tool: claude-code
Verified: 797c616 tree 50ed0362ab35c2a6db142f37e2db98e2182e27d6
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- The app uses AppKit's lifecycle (macos/Sources/App/main.swift), so SwiftUI's Settings scene is unavailable; SettingsWindowController(state:) and present() are the only API main.swift uses

## Tasks
1. **Toolbar-tab Settings window** — AC-001 AC-002
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Tests/SettingsWindowTests.swift`
2. **Docs** — AC-002
   - Files: `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- none

## UI mapping
- Window: `NSTabViewController` (`tabStyle = .toolbar`), window `toolbarStyle = .preference`, `[.titled, .closable]`, 380 pt wide, height from the selected pane; tab icons SF Symbols `gearshape`, `keyboard`, `command`, `book` (design-system addition approved by the user's choice of toolbar tabs).
- General: grouped `Form`; segmented `Picker` "Default language" with its footer; "Menu bar" section with the "Show the Rustkey mark" `Toggle`.
- Typing: "Tone" section, radio-group `Picker` "Style".
- Shortcuts: "Switch language with" section, two `Toggle`s, footer `ShortcutHint.globeNote`.
- Learned Words: count `Text`, `Button` "Clear" (disabled at zero, accessibility label "Clear learned words"), privacy footer.

## Test lock
- `macos/Tests/SettingsWindowTests.swift` sha256:f4e4dc48aeab1cf33a8b3da411b62ede1eab9d6c164ac0f0b2313d42b89d4b44

## Gate log
- 2026-12-04 design-system addition approved by the user (chose Toolbar tabs): toolbar tabs and their SF Symbols go into design-system.md
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M; layout chosen by the user (Toolbar tabs)
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran UI (diff touches areas.ui macos/Sources/**), not asked: low risk
- 2026-12-04 Stage 3: pass

## Deviations
-

## Open questions
-
