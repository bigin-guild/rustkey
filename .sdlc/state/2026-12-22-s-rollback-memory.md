# 2026-12-22-s-rollback-memory
Status: done
Process: 3
Track: S   (footprint: 4 files)
Risk: low
Top model: opus
Base: eba8906
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: eba8906 tree 1a552e81a5c9406315247ba6341a8de6a35fcc3e
Current: Stage 4 – Ship

## Tasks
1. **Failing test** — AC-001
   - Files: `macos/Tests/LearnedWordsTests.swift`
2. **RollbackMemory used by both** — AC-001
   - Files: `macos/Sources/System/AppState.swift`, `macos/InputMethod/InputController.swift`
3. **Changelog** — AC-001
   - Files: `CHANGELOG.md`

## Public Surface
- none

## Gate log
- 2026-12-22 Stage 1: pass
- 2026-12-22 Stage 2: pass — UI review r1 PASS

## Deviations
- 2026-12-22 test-change macos/Tests/LearnedWordsTests.swift What: the three checks of the 100-word cap reordered (word1, word100, then word0). Why: asking for word0 first adds it again and pushes word1 out, so the test's own order failed its last check. Effect: the same three facts are checked; none removed.

## Open questions
-
