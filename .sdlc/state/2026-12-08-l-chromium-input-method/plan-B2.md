# Part plan: 2026-12-08-l-chromium-input-method B2

**Record:** `docs/sdlc/changes/2026-12-08-l-chromium-input-method.md` · **Backlog:** [backlog.md](backlog.md)

The input method `dev.rustkey.inputmethod` ships inside Rustkey.app, is installed on launch, and replaces words in Chrome, Cốc Cốc and Edge with one `insertText`; Rustkey's tap leaves those keys to it while the Rustkey source is selected.

## Tasks

1. **The replaced span in UTF-16** — dropped (deviation): the span the input method replaces is the engine's own rendering, all BMP, so scalars equal UTF-16 units.

2. **Routing** — AC-004, AC-010, AC-014 (AC-015's row lives in the same test)
   - Files: `macos/Sources/Input/InputRoute.swift`, `macos/Tests/InputRouteTests.swift`
   - Test first: the decision table (adopted or not, Rustkey selected or not, Vietnamese, Secure Input, each browser, Electron, others) and a timed loop under 1 ms per decision.
   - Then: `InputRoute.decide(...) -> .tap | .inputMethod | .off`, and `InputRoute.isBrowser(_:)` the input method shares.

3. **The input method's key handling** — AC-005, AC-007, AC-008
   - Files: `macos/InputMethod/InputKeyHandler.swift`, `macos/Tests/InputControllerTests.swift`, `scripts/test-input-controller.sh`
   - Test first: a fake client records calls; a Telex word in a browser gives one insert with range (caret − span, span), span = backspaces − kept, and the tail; no marked text; Secure Input, English, a non-browser client and a passed key insert nothing and return false; a caret shorter than the span ends the word and returns false; the client protocol has no text read.
   - Then: `InputKeyHandler` over a `TextClient` protocol (selected range, insert, bundle ID); the IMK controller adapts `IMKTextInput` to it.

4. **The synthetic fallback selects only the changed letters** — AC-006
   - Files: `macos/Sources/Input/InjectionStrategy.swift`, `macos/Sources/Input/TextInjector.swift`, `macos/Tests/TextInjectorTests.swift`, `macos/Tests/InjectionStrategyTests.swift`, `scripts/test-shell.sh`
   - Test first: the parked branch's injector tests (event sequence for `selectChangedTail`).
   - Then: the parked branch's code (commit 8952e76).

5. **Shared settings** — AC-011
   - Files: `macos/Sources/System/SharedSettings.swift`, `macos/Sources/System/AppState.swift`, `macos/Tests/SharedSettingsTests.swift`, `scripts/test-shared-settings.sh`
   - Test first: settings written by an `AppState` on one defaults suite, then `SharedSettings.load` on the same suite drives an engine to the same output (VNI, new tone style); a learned word saved by one `LearnedWords` is applied after a reload; the input method's load never writes the domain.
   - Then: `SharedSettings` (domain, notification names, read and apply); AppState posts `dev.rustkey.settingsChanged` after each setting and the current mode (`rustkey.currentMode`), and reloads learned words on `dev.rustkey.learnedWordsChanged`.

6. **The bundle and its install** — AC-009
   - Files: `macos/InputMethod/Info.plist`, `macos/InputMethod/main.swift`, `macos/InputMethod/InputController.swift`, `macos/Sources/System/InputMethodInstall.swift`, `scripts/build.sh`, `scripts/test-input-method-bundle.sh`, `macos/Tests/InputMethodInstallTests.swift`
   - Test first: the install decision (missing → copy; older → copy; same or newer → keep; another bundle ID at the path → leave it); the built app holds the bundle with its plist keys and a signature.
   - Then: build.sh compiles and signs the inner bundle; Rustkey copies, registers and (once) enables it on launch.

7. **The tap leaves browser keys to the input method** — AC-004, AC-014
   - Files: `macos/Sources/Input/KeyProcessor.swift`, `macos/Sources/Input/KeyLayout.swift`, `macos/Sources/Input/EventTapManager.swift`, `macos/Sources/App/main.swift`, `macos/Tests/KeyProcessorTests.swift`
   - Test first: `KeyProcessor` with Rustkey's source selected and a Chrome target passes the key and resets; with ABC selected after adoption it changes nothing.
   - Then: `CurrentInputMethod` reports whether Rustkey's source is selected; `InputSourceState` caches enabled and adopted (adopted the first time it is selected); `KeyProcessor` asks `InputRoute`.

## Public Surface

- config `rustkey.currentMode` — AC-011
- config `rustkey.inputSourceAdopted` — AC-014
- config `rustkey.inputSourceOffered` — AC-009
