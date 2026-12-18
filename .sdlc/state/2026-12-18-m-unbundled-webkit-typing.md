# 2026-12-18-m-unbundled-webkit-typing
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-18-m-unbundled-webkit-typing.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 6 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-18
Base: 8b1d73b
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 8b1d73b tree e21ce521f3059d0b5ba11974a66833f071e6d878
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- strategy call site: macos/Sources/Input/KeyProcessor.swift:70 (target.pid available)
- InputRoute.decide stays bundle-ID only: the input method side (macos/InputMethod/InputKeyHandler.swift:40) knows its client only by bundle ID

## Tasks
1. **Process-executable WebKit lookup for apps with no bundle ID** — AC-001 AC-002 AC-004
   - Files: `macos/Sources/Input/InputRoute.swift`, `macos/Tests/InputRouteTests.swift`
2. **Pause for unbundled WebKit apps** — AC-003
   - Files: `macos/Sources/Input/InjectionStrategy.swift`, `macos/Tests/InjectionStrategyTests.swift`
3. **Pass the target pid at the strategy call** — AC-003 AC-005
   - Files: `macos/Sources/Input/KeyProcessor.swift`
4. **Changelog and WebKit gotcha** — AC-005
   - Files: `CHANGELOG.md`, `knowledge/gotchas/webkit-backspace-order.md`

## Public Surface
- none

## Test lock
- `macos/Tests/InjectionStrategyTests.swift` sha256:cfbc7ba08a24bb5523b9a8136868de236c397dc8cc183bddf0f1d6edeee1245e
- `macos/Tests/InputRouteTests.swift` sha256:617de64616440f1dbd2685baf1baed72c06f362cf79519bc2855eaf975f507bf

## Gate log
- 2026-12-18 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-18 Stage 2: pass
- 2026-12-18 review: ran ui (areas.ui: macos/Sources/** touched), not asked: low risk
- 2026-12-18 Stage 3: pass — ui review PASS; AC-005 hand test by owner before merge

## Deviations
- 2026-12-18 README.md What: one sentence in the input source section on apps with no bundle ID Why: README states which apps the input source and the wait cover Effect: docs task gains README.md

## Open questions
-
