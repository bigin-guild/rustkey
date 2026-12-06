# 2026-12-06-s-control-shift-default
Status: done
Process: 3
Track: S   (footprint: 7 files)
Risk: low
Top model: opus
Base: 094743d
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 094743d tree 132ae2d90772edab0adc20f4e23b7810d8bc75f2
Current: Stage 4 – Ship

## Tasks
1. **Control+Shift on a new install, Option+Z kept, both saved** — AC-001 AC-002
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/System/ModeShortcut.swift`, `macos/Tests/ShortcutSettingsTests.swift`
2. **Docs and site** — AC-001
   - Files: `README.md`, `CHANGELOG.md`, `docs/sdlc/design-system.md`, `site/index.html`

## Public Surface
- none

## Gate log
- 2026-12-06 Stage 1: pass
- 2026-12-06 Stage 2: pass — UI r2 PASS

## Deviations
- 2026-12-06 site/llms.txt What: names the Control+Shift tap as the default. Why: it also stated Option+Z. Effect: one more doc file
- 2026-12-06 macos/Tests/GlobeShortcutTests.swift What: its fresh-install check names the Control+Shift tap. Why: it compared with ShortcutSettings' default shortcut, Option+Z, which stays the fallback for existing installs. Effect: one more test file
- 2026-12-06 site/index.html site/llms.txt What: the website copy is taken out and ticketed for the next release's website PR. Why: UI review M1, the site deploys on merge while the offered 0.4.1 starts with Option+Z. Effect: task 2 is docs only; docs/sdlc/todo.md gains the ticket

## Open questions
-
