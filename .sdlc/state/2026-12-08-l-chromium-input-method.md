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
Verified: 139f494 tree fc24a980909fc558112ff82b6ef2a242b99be335
Slice: B5   Slice base: 139f494   Slice gates: none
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
- Routing: `InputRoute.decide` in the tap (KeyProcessor) and `InputRoute.isBrowser(frontmost)` in the input method; both use the frontmost app. The tap checks only whether the Rustkey source is selected (`CurrentInputMethod.rustkeySelected`); any other source types as 0.4.7.
- Settings: Rustkey's `AppState.settingsChanged` posts `dev.rustkey.settingsChanged`; the input method re-reads with `SharedSettings.load` (also on activateServer); the input method posts `dev.rustkey.learnedWordsChanged`, Rustkey reloads its list. Mode for the input method: `rustkey.currentMode`, written by AppState.
- B1–B5 are done and committed; next is Feature close: `state.py advance <f> 3 --gate pass`, then Review over the whole branch from Base da3a5d1 (L: code review by `sdlc:code-reviewer`, plus Security and UI if their rows fire), then Ship.
- B4: the tap in Chrome, Cốc Cốc and Edge selects only the changed letters (`selectChangedTail`); Spotlight keeps whole word. B5: install replaces a same-version copy with other contents; the input method passes keys while an older Rustkey runs (`InputRoute.rustkeyCompatible`, checked on app launch or quit).
- Manual checks still open, on the machine the user tests with: AC-018 (address bar under ABC, `vieejt` → `việt`), AC-001 in Zalo with the Rustkey source selected, the RK icon in the input menu (refreshes only after logout). Builds are ad hoc signed: re-grant Accessibility after each `make app`.
- Install checks run by hand on the Intel Mac (2026-12-08): first launch after 0.4.7 copies, registers and enables once; an older copy is replaced and the running one stopped; the same version is kept.
- Synthetic input bypasses the tap (knowledge/gotchas/testing-the-event-tap.md): manual checks need the user's real key presses.

## Tasks
1. **B1 proof: IMKServer and controller in Rustkey, Chromium keys through insertText, link into Input Methods** — AC-001 AC-002 AC-003
   - Files: `macos/Sources/Input/InputController.swift`, `macos/Sources/App/main.swift`, `macos/Info.plist`, `scripts/build.sh`
2. **B2 input-method bundle, routing, replacement, fallback, shared settings** — AC-004 AC-005 AC-006 AC-007 AC-008 AC-009 AC-010 AC-011
   - Files: `macos/InputMethod/main.swift`, `macos/InputMethod/InputController.swift`, `macos/InputMethod/Info.plist`, `macos/Sources/Input/InputRoute.swift`, `macos/Sources/Input/KeyProcessor.swift`, `macos/Sources/Input/KeyLayout.swift`, `macos/Sources/Input/TextInjector.swift`, `macos/Sources/Input/InjectionStrategy.swift`, `macos/Sources/System/InputMethodInstall.swift`, `macos/Sources/System/SharedSettings.swift`, `macos/Tests/InputRouteTests.swift`, `macos/Tests/InputControllerTests.swift`, `macos/Tests/TextInjectorTests.swift`, `macos/Tests/SharedSettingsTests.swift`, `scripts/build.sh`, `scripts/test-input-controller.sh`, `scripts/test-shared-settings.sh`, `scripts/test-input-method-bundle.sh`, `scripts/test-shell.sh`
3. **B3 docs and the decision record**
   - Files: `README.md`, `CHANGELOG.md`, `knowledge/decisions/input-method-for-chromium.md`, `knowledge/gotchas/input-method-bundle-id.md`, `knowledge/index.md`
4. **B4 the tap selects only the changed letters in the browsers** — AC-006 AC-017 AC-018
   - Files: `macos/Sources/Input/InjectionStrategy.swift`, `macos/Sources/Input/TextInjector.swift`, `macos/Tests/InjectionStrategyTests.swift`, `macos/Tests/TextInjectorTests.swift`, `README.md`, `CHANGELOG.md`
5. **B5 same-version reinstall and the downgrade guard** — AC-019 AC-020 AC-021
   - Files: `macos/Sources/System/InputMethodInstall.swift`, `macos/Sources/Input/InputRoute.swift`, `macos/InputMethod/InputKeyHandler.swift`, `macos/InputMethod/InputController.swift`, `macos/Tests/InputMethodInstallTests.swift`, `macos/Tests/InputRouteTests.swift`, `macos/Tests/InputControllerTests.swift`, `README.md`

## Public Surface
- none

## Test lock
- `macos/Tests/InjectionStrategyTests.swift` sha256:1e608644a0eab27fb60bb731b12ab9aa688c2c1cdc7a254c328dae6eefc80ee3
- `macos/Tests/InputControllerTests.swift` sha256:24cae6140f81b6b2cc0b4b96af4e4d9ea5cb25bdd1590cf7ee3ccd3079f71668
- `macos/Tests/InputMethodInstallTests.swift` sha256:5312cf3753f3b66c44ede47e303897f6c8ffd1917011a77fbe6b861ceffe91c5
- `macos/Tests/InputRouteTests.swift` sha256:10d90cbc2490fd7c06482923ab43ef0fa4a9d412831eaf9228098223cbe0efad
- `macos/Tests/SharedSettingsTests.swift` sha256:28948ebf59ab8b93060090fa11bce2c2e33b3229b3282fbb2ff8e5fc7e062596
- `macos/Tests/TextInjectorTests.swift` sha256:b3228f877bdadeaebf43cbb86cef2fa1a60aa01ad0a0bd7466b43bbf93c0f124
- `scripts/test-input-method-bundle.sh` sha256:b01e554b1b2152fcf6323ad2f6804672bba5f7c28d05679584394b2267727bd7

## Gate log
- 2026-12-08 Stage 1: pass — design approved by the user (Approve plan); L with an architecture change, so not self-approved
- 2026-12-08 B1 gate (recordings 18.19.11, 18.20.35, 18.19.54, every frame read): AC-001 pass (Zalo web: no selection, missing or doubled letter); AC-002 pass (address bar ends right, typed nhấp nháy with suggestions); AC-003 fail (Orca terminal-style prompt: insertText ignored the replacement range and appended, nhaaps → nhaâps)
- 2026-12-08 B1 follow-ups: DEL-in-insert fixes Orca's terminal but corrupts ordinary fields; Chrome and Electron report length 0, so no field discriminator from IMK; proof reverted to range-only, log deleted
- 2026-12-08 Redesign approved by the user (Approve plan): separate input-method bundle, menu in the input menu, no English mode once enabled
- 2026-12-08 Reduced scope approved by the user (Approve plan): Rustkey stays as 0.4.7, the Rustkey source only routes the listed browsers
- 2026-12-08 Scope What: part B4, the tap in Chrome, Cốc Cốc and Edge selects only the changed letters (the parked select-tail branch); AC-006 reworded, AC-017 and AC-018 added Why: the user, after B3: 'include the fix for not replace all word' Effect: under ABC a flash covers the changed letters, not the word; Spotlight keeps whole word
- 2026-12-08 Scope What: part B5, install replaces a same-version copy with other contents, and the input method passes keys through while an older Rustkey runs (AC-019–021); a Settings button that opens Input Sources is a todo Why: the user approved the recommended set after the install checks Effect: a downgrade to 0.4.7 no longer types twice in Chrome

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
- 2026-12-08 AC-009 What: the Info.plist declares no input modes Why: the English mode was dropped ('rustkey chỉ còn chế độ tiếng việt'), so the one source has no modes; AC-009's 'two modes' predates that Effect: test-input-method-bundle.sh checks no modes
- 2026-12-08 AC-006 What: the tap's Chromium path stays today's whole-word Option+Shift+Left (the parked per-letter Shift+Left is dropped), and a field the input method can't replace in is handed to the tap mid-word (the tap follows browser words without typing; dev.rustkey.inputMethodDeclined/Dropped, resumed on a click or app switch) Why: Google Docs reports its caret at 1 (a one-letter buffer), so the input method can't replace two letters there; and Docs lost a selection of 3+ Shift+Left presses (tiêngếng); the user chose whole word Effect: Docs works with today's flash; Zalo and the address bar stay flash-free
- 2026-12-08 test-change macos/Tests/TextInjectorTests.swift What: tests Chromium's whole-word selection instead of per-letter Shift+Left Why: the user chose whole word after Docs broke on 3+ Shift+Left presses
- 2026-12-08 test-change macos/Tests/KeyProcessorTests.swift What: the tap follows a browser's word without typing (instead of dropping it) and takes a declined field over mid-word Why: the hand-over for fields like Google Docs
- 2026-12-08 test-change macos/Tests/InputControllerTests.swift What: adds the decline cases (Docs' caret 1) Why: the hand-over for fields like Google Docs
- 2026-12-08 test-change macos/Tests/InjectionStrategyTests.swift What: back to main's version Why: per-letter selectChangedTail dropped
- 2026-12-08 test-change scripts/test-input-method-bundle.sh What: expects bundle ID dev.rustkey.inputmethod.Rustkey Why: macOS lists an input method only when its ID has text after '.inputmethod.'; dev.rustkey.inputmethod was silently ignored
- 2026-12-08 B2 bundle ID What: dev.rustkey.inputmethod.Rustkey instead of dev.rustkey.inputmethod Why: macOS's input source cache skips an ID ending in .inputmethod (tested: dev.rustkeyx.inputmethod not listed, dev.rustkey.inputmethod.Rustkey listed) Effect: none for users; Rustkey.app keeps dev.rustkey.app
- 2026-12-08 B2 enable What: TISEnableInputSource from Rustkey returns noErr but macOS doesn't add the source to the input menu until the user logs out or adds it in Keyboard settings Why: macOS caches the enabled list (same as ~/minkey/knowledge/gotchas/input-source-not-listed.md) Effect: B3/B4 onboarding tells the user to add Rustkey under Keyboard → Input Sources
- 2026-12-08 AC-006 hand-over withdrawn What: the input method no longer hands a field to the tap; a caret that can't hold the change lets the key through and ends the word (as committed in B2); the tap's Chromium path is today's whole-word selection Why: Docs ignores synthetically built selections (whole word or 3+ Shift+Left), so the tap duplicated words there (vieviêviệt); the user says Docs was already broken in 0.4.7 Effect: Docs gets one-letter changes right and no duplicates; Docs is out of scope
- 2026-12-08 test-change macos/Tests/InputControllerTests.swift What: adds a one-letter-buffer case (Docs' caret 1) Why: records Docs' behaviour after the hand-over was withdrawn
- 2026-12-08 AC-005/AC-007/AC-008 Run What: the rows run the compile and the test themselves instead of scripts/test-input-controller.sh (kept for the shell suite) Why: red --at runs the current test at Base, where the new script does not exist
- 2026-12-08 Scope What: the menu move, the Vietnamese-only change, 'another source turns Rustkey off' and the input method starting Rustkey are withdrawn (AC-012–016 removed; B3 is now the docs part, B4 gone) Why: the user, after trying B2: 'keep the v0.4.7 as-is, just add ime support for chrome and known apps that ime work better than the app' Effect: Rustkey works as 0.4.7 under any source; the Rustkey source only adds the input-method path for the listed browsers; InputSourceState and rustkey.inputSourceAdopted go
- 2026-12-08 test-change macos/Tests/InputRouteTests.swift What: drops the adoption and 'another source turns Rustkey off' cases; another source now stays on the tap Why: the user's reduced scope (Rustkey stays as 0.4.7)
- 2026-12-08 test-change macos/Tests/KeyProcessorTests.swift What: ABC selected types in every app as 0.4.7; the adoption cases go Why: the user's reduced scope
- 2026-12-08 B2 icon What: the input source's icon is a square RK mark (macos/Assets/rustkey-input-source.svg) at 16 and 32 px, a template (TISIconIsTemplate), built by scripts/build.sh Why: the user: the stretched VI badge looked bad, smaller than macOS's icons, and showed VI while Rustkey was in EN Effect: none on typing; the icon refreshes only after logout
- 2026-12-08 B2 files What: macos/Sources/System/AppState.swift changed (settingsChanged callback after each setter, rustkey.currentMode written, reloadLearnedWords) Why: the input method reads Rustkey's settings and mode, so Rustkey must announce each change (AC-011) Effect: none on Rustkey's own behaviour; one distributed notification per settings change
- 2026-12-08 test-change macos/Tests/TextInjectorTests.swift and macos/Tests/InjectionStrategyTests.swift What: Chrome, Cốc Cốc and Edge expect select-changed-tail (Shift+Left per changed letter) instead of whole-word select-then-retype; Spotlight keeps whole word Why: the user asked for the parked fix ('include the fix for not replace all word') Effect: AC-006's tap half and AC-017 test the new path
- 2026-12-08 test-change macos/Tests/TextInjectorTests.swift What: the browsers expect Shift+Left per changed letter and the tail, Spotlight one Option+Shift+Left and the word Why: B4, the user's 'include the fix for not replace all word' Effect: AC-006's tap half tests the changed-letters path
- 2026-12-08 test-change macos/Tests/InputMethodInstallTests.swift What: cases added for B5 (same-version reinstall, the version check, passing keys beside an older Rustkey); no existing case changed Why: B5, approved by the user after the install checks Effect: AC-019–021 have tests
- 2026-12-08 test-change macos/Tests/InputRouteTests.swift What: cases added for B5 (same-version reinstall, the version check, passing keys beside an older Rustkey); no existing case changed Why: B5, approved by the user after the install checks Effect: AC-019–021 have tests
- 2026-12-08 test-change macos/Tests/InputControllerTests.swift What: cases added for B5 (same-version reinstall, the version check, passing keys beside an older Rustkey); no existing case changed Why: B5, approved by the user after the install checks Effect: AC-019–021 have tests

## Open questions
-
