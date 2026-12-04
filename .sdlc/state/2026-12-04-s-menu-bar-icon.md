# 2026-12-04-s-menu-bar-icon
Status: done
Process: 3
Track: S   (footprint: 9 files)
Risk: low
Top model: opus
Base: cd72f63
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: cd72f63 tree 3cf247e70ecb2e180d69f310d9acadb29ac9d69c
Current: Stage 4 – Ship

## Tasks
1. **Load the RK mark and build the status title** — AC-001 AC-002
   - Files: `macos/Sources/App/StatusMark.swift`, `macos/Sources/App/MenuBar.swift`
2. **Bundle the mark and compile the new file** — AC-003
   - Files: `scripts/build.sh`, `scripts/test-shell.sh`
3. **Tests** — AC-001 AC-002
   - Files: `macos/Tests/MenuIconTests.swift`, `scripts/test-menu-icon.sh`
4. **Docs** — AC-003
   - Files: `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Gate log
- 2026-12-04 Stage 1: pass
- 2026-12-04 Stage 2: pass — UI review round 1 PASS; later designs hand-checked by the user

## Deviations
- 2026-12-04 macos/Tests/MenuIconTests.swift What: after the second hand check (separator · instead of |, mark as tall as the cap height) the test and code changed in one step, so the new expectations were not seen failing first. Why: a two-value copy and size tweak the user asked for. Effect: the tests pass against the new values; the earlier bold and size expectations were seen failing first.

## Open questions
-
