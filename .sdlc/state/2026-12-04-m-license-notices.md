# 2026-12-04-m-license-notices
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-license-notices.md   (this feature's record for people)
Track: M   (sized up because: build script, About pane, notices, tests, docs; footprint: 8 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 09b33be
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 09b33be tree 68b98a560be97b5d2b4e2de736a79ea5b7002836
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
-

## Tasks
1. **Bundle the notices and record the data files' source** — AC-001 AC-003
   - Files: `scripts/build.sh`, `ATTRIBUTION.md`, `scripts/test-notices.sh`, `scripts/test-shell.sh`
2. **About opens the bundled notices** — AC-002
   - Files: `macos/Sources/App/AboutNotices.swift`, `macos/Tests/AboutNoticesTests.swift`, `macos/Sources/App/SettingsView.swift`
3. **Docs** — AC-002
   - Files: `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/AboutNoticesTests.swift` sha256:c9e94d3f200c76da3d60ff66e5d240a3283e8eb7efc0aa5d8291f7c0c128da0f
- `scripts/test-notices.sh` sha256:734501972095ea8fec27a86c43febaf801a1f3bdd130c5c9cbd61ff9e8a324a9

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran UI (areas.ui); code and security did not fire (no public surface, 2 source files), not asked: low risk
- 2026-12-05 Stage 3: pass — UI r1 PASS; fixing in passing U-1 read-only copies, U-3..U-8 copy
- 2026-12-05 Stage 2: pass
- 2026-12-05 Stage 3: pass — UI r1 PASS; in-passing fixes verified

## Deviations
- 2026-12-04 macos/Sources/App/SettingsView.swift What: notices open in TextEdit when present, else the default app. Why: LICENSE has no extension and .md may have no default app on a stock Mac. Effect: the Decisions row's NSWorkspace.open becomes open-with-TextEdit.
- 2026-12-04 scripts/test-login-item.sh What: its Settings build lists AboutNotices.swift. Why: SettingsView now uses it. Effect: none on the test's cases.
- 2026-12-05 test-change scripts/test-notices.sh What: also checks the bundled notices are read-only. Why: UI review U-1, TextEdit could save into the sealed bundle.

## Open questions
-
