# 2026-12-06-m-settings-backup
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-m-settings-backup.md   (this feature's record for people)
Track: M   (sized up because: Swift shell: a backup type, AppState restore, a Settings section, strings, test and build scripts; no engine change; footprint: 12 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: af033d3
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: af033d3 tree 8c086f74439fdbd5eece706551dedb58c7a32969
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
SettingsBackup.swift (Codable file, checks, AppState extension); LearnedWords.replace and an internal replaceAbbreviations in AppState.swift; General pane Backup section with save/open panels and alerts; vi strings; SettingsBackup.swift added to every build that compiles SettingsView; docs

## Handoff
-

## Tasks
1. **Backup file and checks** — AC-001 AC-003 AC-004 AC-006
   - Files: `macos/Sources/System/SettingsBackup.swift`, `macos/Tests/SettingsBackupTests.swift`
2. **Restore through AppState** — AC-002
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/System/SettingsBackup.swift`
3. **Settings section and copy** — AC-005
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `scripts/test-shell.sh`, `scripts/build.sh`, `scripts/test-localization.sh`, `scripts/test-app-list.sh`, `scripts/test-login-item.sh`

## Public Surface
- none

## Test lock
- `macos/Tests/LocalizationTests.swift` sha256:eee25ccae6f9cc563deea73cb5fd6de9f57aa9b48d1390227b0f13be4271281c
- `macos/Tests/SettingsBackupTests.swift` sha256:a9a4b948b29a30374d5f37c4ca4a8a2968fe020a6dfe61fb4fe099023a77e0ab

## Gate log
- (oldest first: each new line goes at the bottom of this list)

## Deviations
- 2026-12-06 test-change macos/Tests/SettingsBackupTests.swift What: typesVNI sets the engine to Vietnamese mode before typing a1. Why: the backup's default language is English, so the engine was in English mode and no input method could show; the check was wrong, not the restore. Effect: AC-002 checks VNI as the language shortcut would; the ACs on this file now run it directly so red at Base can build it.
- 2026-12-06 test-change macos/Tests/SettingsBackupTests.swift What: engine probes after restore and relaunch (kq expands, vn doesn't, learned toolbarr stays, the replaced vieetj types việt, new tone style), version 0 refused, unreadable and oversized files refused, problem titles checked, temporary folders removed. Why: code review round 1 H1, L2, L1, L3. Effect: AC-002 and AC-004 assert more; no assertion weakened.
- 2026-12-06 test-change macos/Tests/LocalizationTests.swift What: the Backup refusals are a title and a detail line, one more for an unreadable file, a shorter footer, and the English confirm message and button. Why: UI review M1, M3, M4, L2 and code review F1. Effect: AC-005 checks the new copy in both languages.
- 2026-12-06 test-change macos/Tests/SettingsBackupTests.swift What: engine probes for Quick Telex (ccos), Quick consonants (fas) and Capitalize sentences (. Bá); saving over an existing file, no temporary file left, a read-only folder throws and leaves nothing; a file without read permission is unreadable; the save-failed copy is checked. Why: review cap, the user chose 'Fix all, then ship' (round 2 H1, M1, L1, L2). Effect: AC-002, AC-004 and AC-006 assert more; no assertion weakened.
- 2026-12-06 test-change macos/Tests/LocalizationTests.swift What: the failed-save alert's title and message in both languages. Why: review cap, round 2 L2: a failed save showed the untranslated system error. Effect: AC-005 checks the new copy.

## Open questions
-
