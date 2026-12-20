# 2026-12-20-s-q4-brew-failure-line
Status: done
Process: 3
Track: S   (footprint: 6 files)
Risk: low
Top model: opus
Base: 97d8d05
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 97d8d05 tree a3a46799bf2a2a48e84f0d8cfa3ad31a25bd3e4d
Current: Stage 4 – Ship

## Tasks
1. **Failure line in the brew script** — AC-001
   - Files: `macos/Sources/App/UpdateCheck.swift`, `macos/Tests/UpdateCheckTests.swift`
2. **Docs say a failed update leaves the line** — AC-002
   - Files: `README.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`, `docs/sdlc/todo.md`

## Public Surface
- none

## Gate log
- 2026-12-20 Stage 1: pass
- 2026-12-20 Stage 2: pass — UI review PASS, two findings applied
- 2026-12-20 observed: regressed

## Deviations
-

## Open questions
-
