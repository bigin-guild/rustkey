# 2026-12-04-l-per-app-mode
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-l-per-app-mode.md   (this feature's record for people)
Track: L   (sized up because: —; footprint: 9 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 63fd0cd
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 63fd0cd tree a518cb6c326d0e5e22ae8d52a5414c9acc70e3c5
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- AppState stays AppKit-free; EventTapManager's existing NSWorkspace observer reports the bundle ID through onAppChange — macos/Sources/Input/EventTapManager.swift:52
- setMode with no bundle ID sets the default language, preserving the shipped MenuTests — macos/Sources/System/AppState.swift
- The tap intercepts plain Option+Z before the FFI, resets the word, and calls onModeToggle — macos/Sources/Input/EventTapManager.swift:60
- InputMode and AppModes live in AppState.swift so the shipped test commands (AppState + MenuContent + MenuTests) keep compiling
- The new AppModesTests links CoreGraphics (CGEventFlags) and librustkey_ffi; test-shell.sh builds the release lib first

## Tasks
1. **Per-app mode model and AppState** — AC-001 AC-002 AC-003 AC-004 AC-005
   - Files: `macos/Sources/System/AppState.swift`
2. **Shortcut and frontmost wiring** — AC-004 AC-005 AC-006
   - Files: `macos/Sources/System/ModeShortcut.swift`, `macos/Sources/Input/EventTapManager.swift`, `macos/Sources/App/main.swift`
3. **Settings default language** — AC-003
   - Files: `macos/Sources/App/SettingsView.swift`
4. **Docs and tests** — AC-001 AC-002 AC-003 AC-004 AC-005
   - Files: `macos/Tests/AppModesTests.swift`, `scripts/test-shell.sh`, `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/AppModesTests.swift` sha256:66100a341e815a8a6adefa9bc55362ffb395509acc54d77e5e86ea77f6144097

## Gate log
- 2026-12-04 Stage 1: pass — plan self-approved (L): request maps to ACs; no open questions; decisions settled by the PRD and the shipped code; only the requested scope, nothing irreversible
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 2: pass

## Deviations
- 2026-12-04 test-change macos/Tests/AppModesTests.swift What: the Vietnamese-path assertion reads the word after the tone key (việ) instead of the final key. Why: the final t appends itself and returns no text, so the old assertion could never see a transform. Effect: the test proves the Vietnamese path still transforms.
- 2026-12-04 scripts/build.sh What: adds macos/Sources/System/ModeShortcut.swift to the swiftc file list. Why: the bundle must compile the new shortcut matcher. Effect: none on the plan.
- 2026-12-04 test-change macos/Tests/AppModesTests.swift What: adds the own-bundle-ID guard, the corrupt per-app map and the autorepeat gate. Why: the round-1 reviews found Settings changed the mode, a corrupt entry dropped the whole map, and an autorepeat leaked Option+Z. Effect: all three are pinned by tests.
- 2026-12-04 macos/Sources/App/MenuBar.swift What: adds the disabled Option+Z hint item. Why: the UI review found the global shortcut undiscoverable in the app. Effect: none on the plan.
- 2026-12-04 test-change macos/Tests/AppModesTests.swift What: the corrupt map keeps a good entry that differs from its exclusion default, the shortcut decision covers consume/pass/toggle, and the default-language apply branch is asserted. Why: the round-2 review found those three cases could pass on the old code. Effect: each now fails without its fix.

## Open questions
-
