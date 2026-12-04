# 2026-12-04-m-update-check
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-update-check.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 9 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 33299ba
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 33299ba tree 2517aa89af8dc1f8c0cdb1d5b84bb930ddf87ab9
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Owner chose a click-only check against api.github.com and a §III amendment (2026-12-04)
- SettingsWindowTests compiles SettingsView.swift alone: once AboutPane uses UpdateChecker, test-shell.sh must compile UpdateCheck.swift with it; build.sh lists every Swift file
- Download link is built from the parsed tag, never from html_url (untrusted)

## Tasks
1. **UpdateChecker and the About rows** — AC-001 AC-002 AC-003 AC-004 AC-005
   - Files: `macos/Sources/App/UpdateCheck.swift`, `macos/Sources/App/SettingsView.swift`, `macos/Tests/UpdateCheckTests.swift`, `scripts/build.sh`, `scripts/test-shell.sh`
2. **Privacy amendment and docs** — AC-006
   - Files: `docs/sdlc/constitution.md`, `docs/sdlc/prd.md`, `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/UpdateCheckTests.swift` sha256:4c5d568e5b4a51ebf3f25ccdcc05906f38b4ebb82e2d484c18c5f49c12ffd6a5

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 AC-006 live: built app, real mouse click on Check for Updates → 'Rustkey 0.1.0 is the latest version.'; window grows 404→441 pt with no clipping; make test-shell 13/13 suites pass
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran ui-review (UI: diff touches areas.ui), not asked: low risk
- 2026-12-04 Stage 3: fail — ui-reviewer r1 FAIL: UI-1 high (Accept-Language sent); fixing UI-1 UI-2 UI-3 UI-4 UI-5 UI-7 test first
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 test-change macos/Tests/UpdateCheckTests.swift What: adds the window growing to fit the result. Why: the hand check showed the result line clipped because the window kept the idle pane's height. Effect: SettingsWindowController refits on each status change.
- 2026-12-04 test-change macos/Tests/UpdateCheckTests.swift What: adds a loopback-server test of the headers on the wire, Accept-Language in the request's header set, the VoiceOver announcement and the download label. Why: ui-reviewer r1 UI-1 (system Accept-Language leaked), UI-3, UI-4.

## Open questions
-
