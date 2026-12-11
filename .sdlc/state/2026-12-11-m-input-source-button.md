# 2026-12-11-m-input-source-button
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-11-m-input-source-button.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 7 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-11
Base: 4d1a690
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 4d1a690 tree b7b29a945af9a8d175ebc728101c9b38ec4a946a
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- pattern to copy: login item status read in AppState.refreshLoginItem, refit observers and didBecomeKey in SettingsWindowController (SettingsView.swift ~1430-1455); TIS enabled flag is reliable per knowledge/gotchas/input-method-bundle-id.md

## Tasks
1. **AppState reads the input source through an injected closure** — AC-002 AC-003
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/System/InputMethodInstall.swift`, `macos/Sources/App/main.swift`
2. **General section, copy, refit** — AC-001 AC-002 AC-004
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/SettingsWindowTests.swift`
3. **Docs** — AC-004
   - Files: `README.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`, `docs/sdlc/todo.md`

## Public Surface
- none

## Test lock
- `macos/Tests/InputMethodInstallTests.swift` sha256:64774d64b7eabc0f6ed12cf19b876508a3db5d5f202ed30d60dc6abffc62aa8a
- `macos/Tests/SettingsWindowTests.swift` sha256:ea8d6bd66cd0a7c4cce6e9cf06aeac8a954bd4ba89764ba215c1f338b75cad66

## Gate log
- 2026-12-11 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-11 Stage 2: pass
- 2026-12-11 review: ran ui-review (UI: diff touches areas.ui), not asked: low risk; test-localization and test-login-item pass, app builds
- 2026-12-11 Stage 3: fail — UI review r1 FAIL: UI-1 high, UI-2, UI-3 medium; UI-4 unconfirmed, UI-6, UI-7 low
- 2026-12-11 Stage 2: pass
- 2026-12-11 Stage 3: pass

## Deviations
- 2026-12-11 test-change macos/Tests/SettingsWindowTests.swift What: expects the input source read once as Settings opens, before General shows; AC-003 reworded, AC-005 and two decisions added. Why: UI review r1 UI-1 (high), UI-3, UI-4. Effect: SettingsWindowController reads at init; isAdded(enabled:) treats no listed source as added; InputMethodInstallTests changes.
- 2026-12-11 docs/sdlc/design-system.md macos/Sources/System/AppState.swift What: Nguồn đầu vào added to the fixed terms; refreshInputSource doc comment. Why: reviewer proposal accepted by the user; review r2 R2-1. Effect: docs and a comment.

## Open questions
-
