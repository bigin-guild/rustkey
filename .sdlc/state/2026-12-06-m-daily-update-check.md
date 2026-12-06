# 2026-12-06-m-daily-update-check
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-m-daily-update-check.md   (this feature's record for people)
Track: M   (sized up because: Swift shell: the update checker's schedule, a Settings toggle, a menu item, app wiring, constitution and docs; footprint: 12 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: d726b9a
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: d726b9a tree 9cbe6a8eefc2369643c9ad6ea667f1acbc08260a
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
UpdateChecker takes defaults and a clock, with checksDaily, setChecksDaily and checkIfDue; UpdateNotice for the menu; About toggle; one shared checker in main.swift with an hourly timer; MenuBar item; constitution v1.5.0; vi strings; docs

## Handoff
-

## Tasks
1. **Schedule and setting** — AC-001 AC-002 AC-003
   - Files: `macos/Sources/App/UpdateCheck.swift`, `macos/Tests/DailyUpdateCheckTests.swift`
2. **Menu item and wiring** — AC-004
   - Files: `macos/Sources/App/UpdateCheck.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Sources/App/main.swift`, `macos/Sources/App/SettingsView.swift`
3. **Toggle copy and constitution** — AC-005 AC-006
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/LocalizationTests.swift`, `docs/sdlc/constitution.md`, `scripts/test-shell.sh`

## Public Surface
- none

## Test lock
- `macos/Tests/DailyUpdateCheckTests.swift` sha256:82048392510a608e94c6329163cc41fbc5f8a6200662aadb28b78d15be72e473
- `macos/Tests/LocalizationTests.swift` sha256:2fb3ebd7f26f5f167371ca25f57ca1d28b5f352e63f53802ef98ecf56a6f3c8b

## Gate log
- (oldest first: each new line goes at the bottom of this list)

## Deviations
- 2026-12-06 test-change macos/Tests/DailyUpdateCheckTests.swift What: checksOncePerDay adds a clock set back after a check, and that only user-started checks are announced; menuOffersTheDownload adds the offer surviving a relaunch and a failed automatic check, and ending after an upgrade or an up-to-date check. Why: code review round 1 (M1, M2, L1). Effect: AC-002 and AC-004 test more; nothing weakened.
- 2026-12-06 test-change macos/Tests/LocalizationTests.swift What: the Vietnamese toggle and download copy become 'Tự động kiểm tra cập nhật mỗi ngày' and 'Tải về Rustkey 1.1'. Why: UI review round 1. Effect: AC-005 copy corrected.
- 2026-12-06 test-change macos/Tests/UpdateCheckTests.swift What: the live() test passes defaults: nil. Why: code review L3, so tests don't write the real preferences. Effect: none on any AC.

## Open questions
-
