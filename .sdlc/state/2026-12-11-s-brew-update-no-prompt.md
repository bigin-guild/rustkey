# 2026-12-11-s-brew-update-no-prompt
Status: done
Process: 3
Track: S   (footprint: 5 files)
Risk: low
Top model: opus
Base: c2d5e3c
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: c2d5e3c tree 8e966dc2d4ce5601f6cb7eddac22662b5a7adf4c
Current: Stage 4 – Ship

## Tasks
1. **Script skips brew's prompt and closes its window** — AC-001 AC-002 AC-003
   - Files: `macos/Sources/App/UpdateCheck.swift`, `macos/Tests/UpdateCheckTests.swift`
2. **Docs say the window closes** — AC-004
   - Files: `README.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`

## Public Surface
- none

## Gate log
- 2026-12-11 Stage 1: pass
- 2026-12-11 Stage 2: pass — UI review 2 rounds, PASS

## Deviations
-

## Open questions
-
