# 2026-12-05-m-vietnamese-ui
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-05-m-vietnamese-ui.md   (this feature's record for people)
Track: M   (sized up because: every Swift UI file, the bundle and a new string table; footprint: 15 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-05
Base: 82022a9
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 82022a9 tree 1a0cd405ad417b003a55d3a73bfba9c0c29d2999
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
-

## Tasks
1. **Vietnamese string table and lookups** — AC-001 AC-002 AC-003
   - Files: `macos/Resources/vi.lproj/Localizable.strings`, `macos/Sources/App/SettingsView.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Sources/App/MenuContent.swift`, `macos/Sources/App/UpdateCheck.swift`, `macos/Sources/App/main.swift`, `macos/Sources/System/AppState.swift`, `macos/Tests/LocalizationTests.swift`, `scripts/test-localization.sh`, `scripts/test-shell.sh`
2. **Bundle and docs** — AC-004
   - Files: `macos/Info.plist`, `scripts/build.sh`, `macos/Resources/en.lproj/Localizable.strings`, `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/LocalizationTests.swift` sha256:03acd6c04e2d1da8abf65e3e6d55c782522ad68eac11ab0fda71486c77fa96e5
- `scripts/test-localization.sh` sha256:3dff9a1165a5c3b39b9d773c8ce4671ff40d27be7f815cb8f5a9216df46f5c6c

## Gate log
- 2026-12-05 review: ran UI (areas.ui: macos/Sources); code and security did not fire (no public surface, low risk). Hand check: every Settings pane and the sheet rendered off-screen in Vietnamese, all fit

## Deviations
- 2026-12-05 test-change macos/Tests/LocalizationTests.swift What: the not-installed footer case uses LoginItemStatus.off. Why: the test named a state (.notRegistered) the enum doesn't have, so it didn't compile; the expected copy is unchanged.
- 2026-12-05 test-change docs/sdlc/changes/2026-12-05-m-vietnamese-ui.md What: AC-001 and AC-002's Run cells hold the build and run commands inline instead of calling scripts/test-localization.sh. Why: the red check at Base needs a command that exists there.
- 2026-12-05 test-change macos/Tests/LocalizationTests.swift What: the menu shortcut line expects "Nhấn Option+Z hoặc phím Globe (fn) để chuyển ngôn ngữ". Why: UI review r1 found the old line a fragment that named the key unlike the Shortcuts toggle.

## Open questions
-
