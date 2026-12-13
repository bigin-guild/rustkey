# 2026-12-13-m-webkit-app-typing
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-13-m-webkit-app-typing.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 10 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-13
Base: 753728d
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 753728d tree ba317f61abda9753a08de097848a18a92cf17cfb
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Tap route: KeyProcessor.process calls InputRoute.decide (macos/Sources/Input/KeyProcessor.swift:28) and InjectionStrategy.forBundleID(target.bundleID) (:70)
- IM gate: InputKeyHandler.handle checks InputRoute.isBrowser (macos/InputMethod/InputKeyHandler.swift:34)
- Measured: 0 ms wait 0/5, 5 ms 19/20, 10 and 15 ms 20/20 in a WKWebView contenteditable; probes in the change file's Proof

## Tasks
1. **WebKit detection and routing** — AC-001 AC-002 AC-003
   - Files: `macos/Sources/Input/InputRoute.swift`, `macos/Tests/InputRouteTests.swift`, `macos/InputMethod/InputKeyHandler.swift`, `macos/Tests/InputControllerTests.swift`, `scripts/test-shell.sh`
2. **Tap pause after backspaces** — AC-004 AC-005
   - Files: `macos/Sources/Input/InjectionStrategy.swift`, `macos/Sources/Input/TextInjector.swift`, `macos/Sources/Input/KeyProcessor.swift`, `macos/Tests/InjectionStrategyTests.swift`, `macos/Tests/TextInjectorTests.swift`
3. **Docs** — AC-006
   - Files: `README.md`, `CHANGELOG.md`, `knowledge/decisions/input-method-for-chromium.md`

## Public Surface
- none

## Test lock
- `macos/Tests/InjectionStrategyTests.swift` sha256:3e4c0f5804c613502fa4c31427292e039a2d21c7df9f4146016f391f21a25f2d
- `macos/Tests/InputRouteTests.swift` sha256:61fcd5ff74301aebaca1c91cf300bfc368c548457572d6876371f5d958aee0c6
- `macos/Tests/TextInjectorTests.swift` sha256:0677670b78ce15e6440609188604ce721afcbdac281fdc7c7e3f2b3afea572ef

## Gate log
- 2026-12-13 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-13 scripts/test-shell.sh exits 1 on main too: test-localization.sh reports the vi entry for the input-source footer as unused; pre-existing, not this change
- 2026-12-13 Stage 2: pass
- 2026-12-13 review: ran UI (diff touches areas.ui), not asked: low risk
- 2026-12-13 Stage 3: fail — UI review r1: fix UI-3 (cache), copy UI-1/2/4/5
- 2026-12-13 Stage 2: pass
- 2026-12-13 Stage 3: pass

## Deviations
- 2026-12-13 test-change macos/Tests/InputControllerTests.swift What: the key map gains g (keycode 5). Why: webKitAppFailures types tieesng and crashed on the missing key instead of failing on the route.
- 2026-12-13 test-change macos/Tests/InputRouteTests.swift What: webKitRouteFailures adds an app first not found, then found. Why: UI review r1 UI-3, a cached no for an app not found yet could leave the tap and the input method routing it differently.
- 2026-12-13 Docs task: macos/Sources/App/SettingsView.swift macos/Resources/vi.lproj/Localizable.strings docs/sdlc/design-system.md What: the input-source footer names Tauri apps, its key on the NSLocalizedString line. Why: UI review r1 UI-1; the split line also hid the key from scripts/test-localization.sh, which failed on main. Effect: the footer is one line of copy longer.
- 2026-12-13 test-change macos/Tests/InputRouteTests.swift What: webKitRouteFailures adds an executable unreadable at first, then readable. Why: UI review r2 UI-8, a cached no after a failed read could leave the tap and the input method routing an app differently.

## Open questions
-
