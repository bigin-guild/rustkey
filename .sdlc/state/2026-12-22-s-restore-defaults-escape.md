# 2026-12-22-s-restore-defaults-escape
Status: done
Process: 3
Track: S   (footprint: 3 files)
Risk: low
Top model: opus
Base: eba8906
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: eba8906 tree b4f401ca2e4026c88641d66b6bffebbf295f6cb8
Current: Stage 4 – Ship

## Tasks
1. **Failing test** — AC-001
   - Files: `macos/Tests/SettingsWindowTests.swift`
2. **One confirmation alert** — AC-001
   - Files: `macos/Sources/App/SettingsView.swift`
3. **Changelog** — AC-001
   - Files: `CHANGELOG.md`

## Public Surface
- none

## Gate log
- 2026-12-22 Stage 1: pass
- 2026-12-22 Stage 2: pass — UI review: r1 FAIL fixed, r2 PASS

## Deviations
- 2026-12-22 test-change macos/Tests/SettingsWindowTests.swift What: confirmationAlertFailures moved above refusalAnnouncementFailures' comment, assertions unchanged. Why: UI review UI-2, the comment had ended up on the wrong function. Effect: none on what is checked.
- 2026-12-22 macos/Tests/LocalizationTests.swift, docs/sdlc/design-system.md What: a Vietnamese check that Cancel reads Hủy and carries Escape, and the design system's Abbreviations line says so. Why: UI review UI-1, the English test binary gets Escape on Cancel from NSAlert itself, so it could not catch the bug. Effect: two more files.
- 2026-12-22 CHANGELOG.md What: no changelog entry. Why: a probe on macOS 27.2.1 shows AppKit already binds Escape to Hủy in an app with a Vietnamese localization, so no user-visible fix is proven. Effect: the change is a consolidation; older macOS unchecked.
- 2026-12-22 task 3 What: dropped, CHANGELOG.md is not changed. Why: a probe on macOS 27.2.1 shows AppKit already binds Escape to Hủy in an app with a Vietnamese localization, so no user-visible fix is proven. Effect: the change is a consolidation; older macOS unchecked.
- 2026-12-22 state log What: the earlier entry's words 'it could not catch the bug' are superseded. Why: no bug is proven on macOS 27.2.1. Effect: read that entry as 'could not catch a missing binding'.

## Open questions
-
