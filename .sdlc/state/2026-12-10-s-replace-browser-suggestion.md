# 2026-12-10-s-replace-browser-suggestion
Status: done
Process: 3
Track: S   (footprint: 2 files)
Risk: low
Top model: opus
Base: 1263ab0
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 1263ab0 tree 0667c8dcab55f199d6056b3d53cfe49cd60ff98b
Current: Stage 4 – Ship

## Tasks
1. **Replace the selected suggestion with the word** — AC-001
   - Files: `macos/InputMethod/InputKeyHandler.swift`, `macos/Tests/InputControllerTests.swift`

## Public Surface
- none

## Gate log
- 2026-12-10 Stage 1: pass
- 2026-12-10 Stage 2: pass — no review: low risk, no UI path, no public surface

## Deviations
- 2026-12-10 test-change macos/Tests/InputControllerTests.swift What: the oneInsertFailures suggestion case moves to suggestionFailures and expects the selection replaced. Why: it pinned the 2026-12-08 decision this change reverses. Effect: none on the other cases.

## Open questions
-
