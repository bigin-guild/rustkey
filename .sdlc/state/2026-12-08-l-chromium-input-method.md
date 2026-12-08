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
Verified: 60732d3 tree febb5882938ed23fcd2594048e925e2abaeb5821
Slice: B2   Slice base: 60732d3   Slice gates: none
Current: Stage 2 – Build

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
parts in fresh sessions: B1 the proof (gate), B2 the routing, controller and fallback, B3 install link and docs

## Handoff
- B2 built the input method: `macos/InputMethod/` (InputKeyHandler is the testable core, InputController the IMK adapter), built into `Rustkey.app/Contents/Library/Input Methods/RustkeyInputMethod.app` by build.sh and copied to `~/Library/Input Methods` on launch (`InputMethodInstall`, main.swift `installInputMethod`).
- Routing: `InputRoute.decide` in the tap (KeyProcessor) and `InputRoute.isBrowser(frontmost)` in the input method; both use the frontmost app. `InputSourceState` (KeyLayout.swift) caches enabled and records `rustkey.inputSourceAdopted` on first selection.
- Settings: Rustkey's `AppState.settingsChanged` posts `dev.rustkey.settingsChanged`; the input method re-reads with `SharedSettings.load` (also on activateServer); the input method posts `dev.rustkey.learnedWordsChanged`, Rustkey reloads its list. Mode for the input method: `rustkey.currentMode` (goes in B3 with the English mode).
- B3 needs: the input menu (`IMKInputController.menu()`), commands to Rustkey by distributed notification, hiding the status item once adopted (`InputSourceState`), dropping VI/EN, the shortcut and per-app modes once adopted, the English-list apps passing every key, launching Rustkey from the input method (AC-016).
- Synthetic input bypasses the tap (knowledge/gotchas/testing-the-event-tap.md): manual checks need the user's real key presses.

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

## Test lock
- `macos/Tests/InputControllerTests.swift` sha256:24cae6140f81b6b2cc0b4b96af4e4d9ea5cb25bdd1590cf7ee3ccd3079f71668
- `macos/Tests/InputRouteTests.swift` sha256:10d90cbc2490fd7c06482923ab43ef0fa4a9d412831eaf9228098223cbe0efad
- `macos/Tests/SharedSettingsTests.swift` sha256:28948ebf59ab8b93060090fa11bce2c2e33b3229b3282fbb2ff8e5fc7e062596
- `macos/Tests/TextInjectorTests.swift` sha256:b3228f877bdadeaebf43cbb86cef2fa1a60aa01ad0a0bd7466b43bbf93c0f124
- `scripts/test-input-method-bundle.sh` sha256:b01e554b1b2152fcf6323ad2f6804672bba5f7c28d05679584394b2267727bd7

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
- 2026-12-08 B2 AC-006 What: in the input method, a client with no usable caret ends the word and lets the key through (no Shift+Left); the one-letter Shift+Left path is the tap's, for browsers while Rustkey's source isn't selected Why: the input method is a separate process with no Accessibility grant, so it cannot post key events Effect: no corruption, the word restarts; AC-006's test covers the tap's path
- 2026-12-08 B2 AC-014/AC-015 What: 'enabled' is read as enabled and selected at least once (rustkey.inputSourceAdopted) Why: Rustkey enables its source itself on first launch (AC-009), so enabled alone would turn Rustkey off under ABC right after an update Effect: today's behaviour lasts until the user first picks Rustkey in the input menu
- 2026-12-08 B2 files What: adds macos/InputMethod/InputKeyHandler.swift, macos/Tests/InputMethodInstallTests.swift, macos/Tests/TextInjectorTests.swift, macos/Tests/InjectionStrategyTests.swift, macos/Tests/KeyProcessorTests.swift, rust/ffi/src/lib.rs, macos/Sources/Bridge/vietkey.h, macos/Sources/App/main.swift, macos/Sources/Input/EventTapManager.swift Why: the testable key handling, install decision and the UTF-16 span (FFI) need their own files; plan-B2.md lists them Effect: none on scope
- 2026-12-08 B2 task 1 What: dropped, no FFI change (no replaced_utf16) Why: a word's shown text holds only what the engine rendered from ASCII letters (keycode.rs input_for_char), all BMP and precomposed, so the span backspaces − kept in scalars equals its UTF-16 length; the new text can be anything, since insertText takes any string Effect: rust/ffi and vietkey.h unchanged
- 2026-12-08 B2 routing What: both the tap and the input method route by the frontmost app (the input method reads NSWorkspace's frontmost, not the IMK client's bundle ID) Why: Spotlight's panel takes keys without becoming frontmost; routing the tap by frontmost and the input method by client would leave Spotlight over Chrome typed by neither, and asking Accessibility for the focused app on every key costs too much (§IV) Effect: a panel over a browser (Spotlight) is typed by the input method's insertText; check by hand
- 2026-12-08 test-change macos/Tests/SharedSettingsTests.swift What: AppState's announce hook is a closure counted by the test instead of a notification name; the learned-word check now requires the restored word instead of accepting no result Why: keeping the notification names out of AppState.swift spares every other test that compiles it a new source file; the looser check passed vacuously
- 2026-12-08 test-change scripts/test-input-method-bundle.sh What: compiles InputRoute.swift with the install code Why: the input method's bundle ID moved to InputRoute.inputMethodBundleID, shared with the tap
- 2026-12-08 task 4 What: B4 (docs, CHANGELOG, cask, decision record) not started in B2 Why: its own later part Effect: none yet
- 2026-12-08 AC-011 Run What: the row runs the compile and the test itself instead of scripts/test-shared-settings.sh (which stays, for the shell suite) Why: red --at runs the current test at Base, where the new script does not exist yet

## Open questions
-
