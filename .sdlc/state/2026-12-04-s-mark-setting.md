# 2026-12-04-s-mark-setting
Status: done
Process: 3
Track: S   (footprint: 8 files)
Risk: low
Top model: opus
Base: 16c7ead
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 16c7ead tree 6e7734e9810a2aa0b04f420d037ba84a16b252a5
Current: Stage 4 – Ship

## Tasks
1. **Persisted show-mark setting** — AC-001
   - Files: `macos/Sources/System/AppState.swift`
2. **Status item content and Settings toggle** — AC-002 AC-003
   - Files: `macos/Sources/App/StatusMark.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Sources/App/SettingsView.swift`
3. **Tests** — AC-001 AC-002
   - Files: `macos/Tests/MenuIconTests.swift`
4. **Docs** — AC-003
   - Files: `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- config `rustkey.showMark` — AC-001

## Gate log
- 2026-12-04 Stage 1: pass
- 2026-12-04 Stage 2: pass — UI review PASS; code review round 1 fixed, round 2 PASS

## Deviations
-

## Open questions
-
