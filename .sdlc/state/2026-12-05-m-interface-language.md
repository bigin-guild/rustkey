# 2026-12-05-m-interface-language
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-05-m-interface-language.md   (this feature's record for people)
Track: M   (sized up because: a new setting with a relaunch path across AppState, General pane, strings and tests; footprint: 8 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-05
Base: 5191bfa
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 5191bfa tree 68cd78214532c327d5af40017b59b5cee1f925f1
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Define done 2026-12-05, low risk: Build starts without approval (`state.py advance 2026-12-05-m-interface-language 2`), on branch `2026-12-05-m-interface-language` off main 5191bfa.
- InterfaceLanguageTests.swift takes the case name as its first argument (pickerChoices, choiceWritesOwnDomain, existingValueIsShown, restartNoticeFollowsChoice, relaunchWaitsThenOpens), as LocalizationTests does with vi/en; tests use a throwaway suite name as `languageDomain` and remove it after.
- Run cells stay inline (no new script): `verify.py red --at <Base>` needs commands that exist at Base. Wire the test into scripts/test-shell.sh too.
- New strings need entries in macos/Resources/vi.lproj/Localizable.strings or `scripts/test-localization.sh coverage` fails; language names use `Text(verbatim:)`. Suggested Vietnamese: "Interface language" = "Ngôn ngữ giao diện", "Follow macOS" = "Theo macOS", "Restart Now" = "Khởi động lại", footer "Rustkey sẽ khởi động lại để đổi ngôn ngữ."
- The Command Line Tools have no SwiftUI macros: no `@State`; keep picker state in AppState.
- Hand check: render the General pane off-screen in en and vi (pattern in scratchpad render-vi.swift: compile with the five App/System files, run with `-AppleLanguages '(vi)'` beside vi.lproj/en.lproj copies), and try Restart Now once in the built app (`make app`).
- Review: UI (areas.ui) fires; no public surface.

## Tasks
1. **Language setting in AppState** — AC-002 AC-003
   - Files: `macos/Sources/System/AppState.swift`, `macos/Tests/InterfaceLanguageTests.swift`
2. **Picker, restart notice and relaunch** — AC-001 AC-004 AC-005
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/InterfaceLanguageTests.swift`, `scripts/test-shell.sh`
3. **Docs** — AC-001
   - Files: `README.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`

## Public Surface
- none

## Test lock
- `macos/Tests/InterfaceLanguageTests.swift` sha256:94e0682efb5d9833235211fe974a1848f42884a5c97922e637683c4e5b1237a9

## Gate log
- 2026-12-05 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-05 hand check: General pane rendered off-screen in vi (521 pt) and en (493 pt) with a pending choice; picker, Restart Now and footer show, language names verbatim, no scroll. scripts/test-shell.sh: exit 0.
- 2026-12-05 Stage 2: pass
- 2026-12-05 review: ran ui (areas.ui touched), not asked: low risk
- 2026-12-05 Stage 2: pass
- 2026-12-05 Stage 3: pass

## Deviations
- 2026-12-05 macos/Tests/LocalizationTests.swift What: added the picker's language names and the restart copy to the vi and en copy checks. Why: AC-001 says the language names read the same in both interfaces, which only a run under each language shows. Effect: one more test file; no product change.
- 2026-12-05 test-change macos/Tests/InterfaceLanguageTests.swift What: the expected footer copy is now "Restart Rustkey to change its language." Why: UI review U-2: the old wording read as if Rustkey restarts on its own. Effect: same assertion, new copy.
- 2026-12-05 macos/Sources/App/SettingsView.swift What: the language picker sits in its own "Language" section, and the footer only shows with the restart row; Vietnamese Restart Now is "Khởi động lại ngay". Why: UI review U-1, U-3, U-4. Effect: one more string (Language), design-system list updated.

## Open questions
-
