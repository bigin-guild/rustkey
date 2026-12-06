# 2026-12-06-m-learned-words-edit
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-m-learned-words-edit.md   (this feature's record for people)
Track: M   (sized up because: a sheet, an AppState API and its tests: 5 files; footprint: 7 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: 5abe6b3
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 5abe6b3 tree 2909c4f9a3f2134a23ac4fbb841ec74572fa96cf
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
test-first: Swift shell tests, then LearnedWords.remove, AppState.learnedWords, the sheet

## Handoff
-

## Tasks
1. **Remove and add** — AC-001 AC-002 AC-004
   - Files: `macos/Sources/System/AppState.swift`, `macos/Tests/LearnedWordsTests.swift`
2. **Sheet and copy** — AC-003
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/LocalizationTests.swift`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/AppListTests.swift` sha256:72aa12a0b4ad0344244274bba0ea89c7cddb4c20e60729bee5d3373246ca0ce7
- `macos/Tests/LearnedWordsTests.swift` sha256:9ad5486f4a84bd60dc939709655afbfffe97d67cd1877b9a0db43b7c15d5d61c

## Gate log
- (oldest first: each new line goes at the bottom of this list)

## Deviations
- 2026-12-06 test-change macos/Tests/LearnedWordsTests.swift What: the unsaved-removal case locks the folder with the immutable flag instead of making it 0500. Why: saving sets the folder back to 0700 first, so a 0500 folder never refused the write. Effect: the case now exercises a save that fails.
- 2026-12-06 test-change macos/Tests/LocalizationTests.swift What: the Vietnamese caption is reworded and the refusal message is checked in both languages. Why: UI review round 1 found the caption unclear and the refusal silent. Effect: the copy the sheet shows on a refused word is tested.

## Open questions
-
