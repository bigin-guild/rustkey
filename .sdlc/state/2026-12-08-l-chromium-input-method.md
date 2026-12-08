# 2026-12-08-l-chromium-input-method
Status: active
Process: 3
Change: docs/sdlc/changes/2026-12-08-l-chromium-input-method.md   (this feature's record for people)
Track: L   (sized up because: approach still unclear: a new InputMethodKit path, proven by a gate part first; footprint: 12 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-08
Base: da3a5d1
Owner: tam.mai@bigin.vn
Tool: claude-code
Slice: B1   Slice base: 2540b87   Slice gates: none
Verified: 2540b87 tree b9c9db24aba729d9a99bca60f1c208c3ec43f949
Current: Stage 2 – Build

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
parts in fresh sessions: B1 the proof (gate), B2 the routing, controller and fallback, B3 install link and docs

## Handoff
- Recordings 16.32.07 and 17.36.04 on the Desktop; scan method: ffmpeg fps=60, crop the text row, count saturated pixels
- Parked one-letter fix: branch 2026-12-08-m-chrome-select-tail commit 8952e76 (TextInjector selectChangedTail, tests)
- KeyProcessor.process routes per key; CurrentInputMethod (KeyLayout.swift:141) already passes keys through while another input method is current: Rustkey's own source must be exempted
- Synthetic input bypasses the tap (knowledge/gotchas/testing-the-event-tap.md): the gates need the user's real key presses

## Tasks
1. **B1 proof: IMKServer and controller in Rustkey, Chromium keys through insertText, link into Input Methods** — AC-001 AC-002 AC-003
   - Files: `macos/Sources/Input/InputController.swift`, `macos/Sources/App/main.swift`, `macos/Info.plist`, `scripts/build.sh`
2. **B2 input-method bundle, routing, replacement, fallback, shared settings** — AC-004 AC-005 AC-006 AC-007 AC-008 AC-009 AC-010 AC-011 AC-014
   - Files: `macos/InputMethod/main.swift`, `macos/InputMethod/InputController.swift`, `macos/InputMethod/Info.plist`, `macos/Sources/Input/InputRoute.swift`, `macos/Sources/Input/KeyProcessor.swift`, `macos/Sources/Input/KeyLayout.swift`, `macos/Sources/Input/TextInjector.swift`, `macos/Sources/Input/InjectionStrategy.swift`, `macos/Sources/System/InputMethodInstall.swift`, `macos/Sources/System/SharedSettings.swift`, `macos/Tests/InputRouteTests.swift`, `macos/Tests/InputControllerTests.swift`, `macos/Tests/TextInjectorTests.swift`, `macos/Tests/SharedSettingsTests.swift`, `scripts/build.sh`, `scripts/test-input-controller.sh`, `scripts/test-shared-settings.sh`, `scripts/test-input-method-bundle.sh`, `scripts/test-shell.sh`
3. **B3 menu into the input menu, no English mode once enabled, input method starts Rustkey** — AC-012 AC-013 AC-015 AC-016
   - Files: `macos/InputMethod/InputMenu.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Sources/App/MenuContent.swift`, `macos/Sources/System/AppState.swift`, `macos/Sources/Input/EventTapManager.swift`, Settings views for the shortcut and per-app rows, `macos/Tests/InputMenuTests.swift`, `scripts/test-input-menu.sh`
4. **B4 docs and the decision record**
   - Files: `README.md`, `CHANGELOG.md`, onboarding text, cask, `knowledge/decisions/input-method-for-chromium.md`, `knowledge/index.md`

## Public Surface
- none

## Gate log
- 2026-12-08 Stage 1: pass — design approved by the user (Approve plan); L with an architecture change, so not self-approved
- 2026-12-08 B1 gate (recordings 18.19.11, 18.20.35, 18.19.54, every frame read): AC-001 pass (Zalo web: no selection, missing or doubled letter); AC-002 pass (address bar ends right, typed nhấp nháy with suggestions); AC-003 fail (Orca terminal-style prompt: insertText ignored the replacement range and appended, nhaaps → nhaâps)
- 2026-12-08 B1 follow-ups: DEL-in-insert fixes Orca's terminal but corrupts ordinary fields; Chrome and Electron report length 0, so no field discriminator from IMK; proof reverted to range-only, log deleted
- 2026-12-08 Redesign approved by the user (Approve plan): separate input-method bundle, menu in the input menu, no English mode once enabled

## Deviations
- 2026-12-08 task 1 What: B1's proof is a separate throwaway bundle (dev.rustkey.inputmethod.proof, its own engine instance) built outside the repo, not InputController.swift in Rustkey.app Why: macOS registers an input method only when its bundle ID contains 'inputmethod'; Rustkey.app is dev.rustkey.app, and changing it moves every user's settings domain and Accessibility grant, a decision for the user after the gate Effect: B1 changes no product file; the one-process decision and the bundle ID go to the user with B1's result
- 2026-12-08 scope cut B1 What: AC-003 (Orca) removed; routing limited to Chrome, Cốc Cốc and Edge Why: B1 showed Orca's terminal ignores the replacement range and Electron reports no document length, so an input method can't tell terminals from text fields; the user chose browsers first Effect: Electron apps keep the tap; a later change
- 2026-12-08 task 3 What: adds the bundle ID change and a settings copy (AC-011; files macos/Sources/System/SettingsMigration.swift macos/Tests/SettingsMigrationTests.swift scripts/test-settings-migration.sh macos/Info.plist) Why: macOS registers an input method only with 'inputmethod' in its bundle ID; the user chose to rename Rustkey over a second bundle Effect: one process as designed; users grant Accessibility again once
- 2026-12-08 Redesign What: task 3's bundle rename withdrawn; the input method is its own bundle dev.rustkey.inputmethod inside Rustkey.app (Rustkey keeps dev.rustkey.app, no settings copy; AC-011 is now shared settings); Rustkey's menu moves into the input menu and the menu bar item goes once the source is enabled (AC-012–016); no English mode once enabled (AC-013); backlog re-split into B2 bundle+routing+sync, B3 menu and modes, B4 docs Why: the user's choices 'không đổi id mà thêm id cho ime', 'Gộp vào việc này', 'rustkey chỉ còn chế độ tiếng việt' Effect: two processes; the Rustkey input source becomes how Rustkey is turned on and off; plan re-approved

## Open questions
-
