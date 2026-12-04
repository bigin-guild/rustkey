# 2026-12-04-m-launch-at-login
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-launch-at-login.md   (this feature's record for people)
Track: M   (sized up because: 6 files: shell state, settings, app entry, tests, docs; footprint: 7 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: cdf91ba
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: cdf91ba tree a51d687283c070fcfe7e78f47694bf4b6c13fb9f
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- AppState's default LoginItem must stay .none so test binaries never register: macos/Sources/System/AppState.swift

## Tasks
1. **Login item seam and first-launch registration in AppState** — AC-001 AC-002 AC-003 AC-004 AC-005 AC-006
   - Files: `macos/Sources/System/AppState.swift`, `macos/Tests/LoginItemTests.swift`, `scripts/test-login-item.sh`, `scripts/test-shell.sh`
2. **Live SMAppService wiring at launch** — AC-001
   - Files: `macos/Sources/App/main.swift`
3. **General pane Startup section** — AC-007
   - Files: `macos/Sources/App/SettingsView.swift`
4. **Docs** — AC-007
   - Files: `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- config `rustkey.loginItemOffered` — AC-003

## Test lock
- `macos/Tests/LoginItemTests.swift` sha256:ddfd21a491121e276b8ebd03d845590d674417deba1358560112a7839a486eac

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran code, UI (Public Surface config key; areas.ui), not asked: low risk
- 2026-12-04 Stage 3: fail — round 1: code FAIL (CR-1..7), UI FAIL (UI-1..3); fixing
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: fail — round 2: code FAIL (CR2-1 high; CR2-2, CR2-3), UI PASS with UI-6; user chose one more fix round
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 test-change macos/Tests/LoginItemTests.swift What: the toggle and refusal cases launch an installed copy whose first launch already ran, instead of a Desktop copy. Why: review CR-4 made the toggle refuse copies outside Applications; those cases were about the toggle, not the location.
- 2026-12-04 macos/Tests/LoginItemReviewTests.swift, scripts/test-login-item.sh What: a second test binary for the round-1 review fixes (approval shown as off, no retry after a refused first registration, no toggle registration outside Applications, refused removal explained, stale refusal cleared, window refit and status refresh on return). Why: review round 1 findings CR-1..7, UI-1..3. Effect: run by test-login-item.sh with the AC tests.

## Open questions
-

## UI mapping
- Settings → General gains a `Section` with header "Startup": a SwiftUI `Toggle` ("Open at login") and, only while macOS awaits approval, a plain `Button` ("Open Login Items Settings…"); footer text from `LoginItemCopy` (default, needs-approval and refused states). Grouped `Form`, system font and semantic colors only (design-system.md: Platform and type, Color, Layout); no new icons, no new tab.
