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
2. **B2 routing, controller replacement and fallback** — AC-004 AC-005 AC-006 AC-007 AC-008 AC-010
   - Files: `macos/Sources/Input/InputRoute.swift`, `macos/Sources/Input/InputController.swift`, `macos/Sources/Input/KeyProcessor.swift`, `macos/Sources/Input/KeyLayout.swift`, `macos/Sources/Input/TextInjector.swift`, `macos/Sources/Input/InjectionStrategy.swift`, `macos/Tests/InputRouteTests.swift`, `macos/Tests/InputControllerTests.swift`, `macos/Tests/TextInjectorTests.swift`, `scripts/test-input-controller.sh`, `scripts/test-shell.sh`
3. **B3 install link, bundle check, docs and the decision record** — AC-009
   - Files: `macos/Sources/System/InputMethodLink.swift`, `scripts/test-input-method-bundle.sh`, `README.md`, `CHANGELOG.md`, `knowledge/decisions/input-method-for-chromium.md`, `knowledge/index.md`

## Public Surface
- none

## Gate log
- 2026-12-08 Stage 1: pass — design approved by the user (Approve plan); L with an architecture change, so not self-approved

## Deviations
-

## Open questions
-
