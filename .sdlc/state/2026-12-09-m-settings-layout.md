# 2026-12-09-m-settings-layout
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-09-m-settings-layout.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 9 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-09
Base: 969f189
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 4145977 tree 424e2ddd69c8d84aac14a5e65d74afceaabfb973
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [x] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- the user approved the layout in Define (header Layout): segmented method and tone, details in help, General footers only when action is needed
- SettingsTab.allCases order is the tab order and the opening tab: macos/Sources/App/SettingsView.swift:6

## Tasks
1. **Tab order and the Typing and General panes** — AC-001 AC-002 AC-004 AC-005
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Tests/SettingsWindowTests.swift`, `macos/Tests/LoginItemReviewTests.swift`
2. **Copy** — AC-003
   - Files: `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/LocalizationTests.swift`
3. **Docs** — AC-005
   - Files: `README.md`, `CHANGELOG.md`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/LocalizationTests.swift` sha256:e3d07abc207742b5c322ac86e0917515b52e7296e606cf2d692d0e07ed82bc35
- `macos/Tests/LoginItemReviewTests.swift` sha256:abc69c9e7ed312879d6209683a679ce1e1b70ece2e3cdaec92d36522206f5376
- `macos/Tests/SettingsWindowTests.swift` sha256:29ce280d58f4aeb108ee7240ed79290ef00067740c50e97a18628d4bb3c8b32b

## Gate log
- 2026-12-09 Stage 1: pass — plan approved by the user (Layout question): low-risk M
- 2026-12-09 Stage 2: pass
- 2026-12-09 review: ran ui (diff touches areas.ui macos/Sources/**), not asked: low risk; code not fired (no public surface, 1 source file, under 300 lines)
- 2026-12-09 Stage 3: pass — ui r1 PASS; UI-1, UI-2 mediums and UI-5 fixed now; UI-4 ticket; UI-3 for the manual check
- 2026-12-09 Stage 2: pass
- 2026-12-09 Stage 3: pass — ui r1 PASS; mediums fixed, verify PASS
- 2026-12-09 Stage 4: pass — user asked to move the footer text to each related item
- 2026-12-09 Stage 2: pass
- 2026-12-09 Stage 3: pass — per-item captions as the user asked; verify PASS
- 2026-12-09 Stage 2: pass — handover: verify PASS on the Mac mini with Xcode's toolchain
- 2026-12-09 review: ran code, ui (308 added code lines > 300; diff touches areas.ui), not asked: low risk; the earlier ui r1 predates the handover edits
- 2026-12-09 Stage 2: pass — CR-1 docs fixed; UI-1..UI-7 fixed; verify PASS
- 2026-12-09 Stage 2: pass — CR-2, CR-4 fixed; verify PASS; AC-005 checked by rendering every tab in EN and VI
- 2026-12-09 Stage 3: pass — code r2 PASS, ui r1 PASS; fixes verified; AC-005 rendered

## Deviations
- 2026-12-09 test-change macos/Tests/LoginItemReviewTests.swift What: theWindowRefitsAndRefreshes reads the General tab by its index, not the first tab Why: General is no longer the first tab (AC-001); the test measured Typing's pane
- 2026-12-09 Base What: moved from a40176d to 969f189 (main after PR #95) Why: #95 changed SettingsView.swift and vi.lproj/Localizable.strings; reapplied without conflicts Effect: none on scope
- 2026-12-09 test-change macos/Tests/LocalizationTests.swift What: the method footer adds a Telex-only line while VNI is chosen; the Vietnamese row label Method is Cách gõ, apart from the header Kiểu gõ Why: UI review round 1 UI-1, UI-2
- 2026-12-09 test-change macos/Tests/SettingsWindowTests.swift What: adds the VNI footer refit case Why: UI review round 1 UI-2 adds a footer line under VNI; a pane that changes height must refit (recurring defect)
- 2026-12-09 test-change macos/Tests/LocalizationTests.swift What: the method footer becomes the selected method's example under the picker and Telex only under each Quick toggle Why: the user asked for each text beside its item (screenshot of the footer)
- 2026-12-09 test-change macos/Tests/SettingsWindowTests.swift What: the VNI refit case now names the Telex-only lines Why: the user asked for each text beside its item
- 2026-12-09 AC-003 What: reworded for the per-item lines Why: the user's request after seeing the footer Effect: no shared footer in Input method
- 2026-12-09 handover What: committed every change in the working tree for the Mac mini to build and release, including edits made outside this session after the last passing verify (Learned Words tab renamed Text with a TextPane, Updates moved from About to General, matching test and doc edits) Why: the user asked to commit everything for the handover Effect: the tree is unverified; UpdateCheckTests fails at this commit (the window did not grow for the result); AC-005 not yet tried by hand; ship.py not run
- 2026-12-09 handover What: Owner tam.mai@bigin.vn -> tammai.it@gmail.com (the Mac mini) Why: the user moved the fix, verify and Ship to the Mac mini and chose to take over Effect: none on scope
- 2026-12-09 test-change macos/Tests/SettingsWindowTests.swift What: tab labels Typing, Shortcuts, Text, General, About; the window width 420; an Escape-restore refit case on Shortcuts Why: the user's edits outside the session (the Text tab, Escape restore on Shortcuts, a wider window), kept at the handover
- 2026-12-09 test-change macos/Tests/LocalizationTests.swift What: the Text tab title, the learned words count, the Escape footer, the abbreviations footer with the privacy line, the badge toggle label Why: the user's edits outside the session, kept at the handover
- 2026-12-09 test-change macos/Tests/LoginItemReviewTests.swift What: General is read by its index after the tab order changed again (Text before General) Why: the user's edits outside the session, kept at the handover
- 2026-12-09 task 1 What: adds macos/Tests/UpdateCheckTests.swift (AC-006: Updates in General make no request on opening and the window grows for a result) Why: the user moved Updates from About to General outside the session Effect: AC-006 added; AC-001, AC-003, AC-004, AC-005 reworded for the Text tab, Escape on Shortcuts and the 420 pt window
- 2026-12-09 toolchain What: Swift steps on the Mac mini run with DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer Why: the active Command Line Tools lack the SwiftUIMacros plugin that @State (added by #95) needs, so every Settings build fails there Effect: none on the code; the user may run xcode-select -s to make it permanent
- 2026-12-09 review round 1 fixes What: files site/index.html and SECURITY.md (Update in Terminal and Check for Updates are in Settings → General) Why: code review r1 CR-1, the docs sent users to About Effect: none on scope
- 2026-12-09 review round 2 fixes What: files docs/sdlc/constitution.md (§III wording, v1.5.1, the rule unchanged), docs/sdlc/prd.md and macos/Sources/App/UpdateCheck.swift (comments): the update check is in Settings → General Why: code review r2 CR-2, CR-4 Effect: none on scope

## Open questions
- Handover to the Mac mini: run verify, fix UpdateCheckTests (and check the change file's ACs against the Text tab and Updates in General), try AC-005 by hand, then ship
