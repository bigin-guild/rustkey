# 2026-12-06-m-escape-learns-twice
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-m-escape-learns-twice.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 14 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: 79731a2
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 79731a2 tree b63c13986ec5aeabb1e22172479f4f4c1e8a7df4
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- learn(_:) is called by Restore and tests to add a word at once: keep it; Escape goes through escapeRolledBack (main.swift:55 wires onEscapeWord)
- KeyProcessor.process: Learning.shouldLearn fires onEscape before injection (KeyProcessor.swift ~38)

## Tasks
1. **Escape learns on the second roll-back; the switch in AppState** — AC-001 AC-002 AC-004
   - Files: `macos/Sources/System/AppState.swift`, `macos/Tests/LearnedWordsTests.swift`
2. **Escape off: the key reaches the app and ends the word** — AC-003
   - Files: `macos/Sources/Input/KeyProcessor.swift`, `macos/Sources/Input/EventTapManager.swift`, `macos/Sources/App/main.swift`, `macos/Tests/KeyProcessorTests.swift`
3. **Backup holds the switch** — AC-004
   - Files: `macos/Sources/System/SettingsBackup.swift`, `macos/Tests/SettingsBackupTests.swift`
4. **Settings switch and footer, English and Vietnamese** — AC-005
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/LocalizationTests.swift`
5. **Docs** — AC-001 AC-003
   - Files: `README.md`, `CHANGELOG.md`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/KeyProcessorTests.swift` sha256:eb086474d14786174464e6a65b23d37bdc444f05dec36ad49e9bb1905b230763
- `macos/Tests/LearnedWordsTests.swift` sha256:1c0388c54b4986978fe4d9cf120d31032745ed4627479a50e8731995ef6993ac
- `macos/Tests/LocalizationTests.swift` sha256:13ceb9dcc5abecd14890a34d90ebfa6c9b276e4489d755e9014bbd38ee46a41c

## Gate log
- 2026-12-06 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-06 Stage 2: pass
- 2026-12-06 review: ran code, ui (more than 5 source files; areas.ui), not asked: low risk
- 2026-12-06 Stage 3: fail — code review r1: CR1-1..3 bugs to fix; UI r1 mediums UR1-M1, M2
- 2026-12-06 Stage 2: pass
- 2026-12-06 Stage 3: pass — code r2 PASS, UI r1 PASS

## Deviations
- 2026-12-06 test-change macos/Tests/LearnedWordsTests.swift What: tests for the round 1 findings (CR1-1..3, CR1-5, UR1-M1, UR1-M2). Why: each finding is fixed test first; the footer now depends on the switch and says học
- 2026-12-06 test-change macos/Tests/KeyProcessorTests.swift What: tests for the round 1 findings (CR1-1..3, CR1-5, UR1-M1, UR1-M2). Why: each finding is fixed test first; the footer now depends on the switch and says học
- 2026-12-06 test-change macos/Tests/LocalizationTests.swift What: tests for the round 1 findings (CR1-1..3, CR1-5, UR1-M1, UR1-M2). Why: each finding is fixed test first; the footer now depends on the switch and says học
- 2026-12-06 rust/ffi/src/lib.rs macos/Sources/Bridge/vietkey.h What: vietkey_end_word ends the word without clearing the sentence state. Why: CR1-1, Escape off must keep a pending capital as the engine's own Escape does. Effect: one FFI export

## Open questions
-
