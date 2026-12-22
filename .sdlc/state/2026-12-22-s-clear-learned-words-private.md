# 2026-12-22-s-clear-learned-words-private
Status: done
Process: 3
Track: S   (footprint: 5 files)
Risk: low
Top model: opus
Base: fc75998
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: fc75998 tree 9ebc8d15a88edc12aa36a7077a7e94f4d319c1b3
Current: Stage 4 – Ship

## Tasks
1. **Clear writes the empty file privately** — AC-001
   - Files: `macos/Sources/System/AppState.swift`, `macos/Tests/LearnedWordsTests.swift`, `CHANGELOG.md`
2. **Tests leave no temporary files; no warning in the update test** — AC-001
   - Files: `macos/Tests/AboutNoticesTests.swift`, `macos/Tests/InputRouteTests.swift`, `macos/Tests/InputControllerTests.swift`, `macos/Tests/UpdateCheckTests.swift`, `scripts/test-shell.sh`, `scripts/test-input-controller.sh`

## Public Surface
- none

## Gate log
- 2026-12-22 Stage 1: pass
- 2026-12-22 Stage 2: pass — UI review r1 PASS; one note outside the change filed as a todo

## Deviations
-

## Open questions
-
