# 2026-12-04-m-single-instance
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-single-instance.md   (this feature's record for people)
Track: M   (sized up because: 5 files: new shell type, app entry, build and test scripts, docs; footprint: 6 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 14dc641
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 14dc641 tree 9b5ec3daaf9402330dc0c13b52ddeefa7ca86fa9
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- the check must run before AXIsProcessTrustedWithOptions and the tap in applicationDidFinishLaunching: macos/Sources/App/main.swift:17

## Tasks
1. **Find another running copy** — AC-001
   - Files: `macos/Sources/System/SingleInstance.swift`, `macos/Tests/SingleInstanceTests.swift`, `scripts/test-shell.sh`
2. **Quit a second copy and show Settings on reopen** — AC-002 AC-003
   - Files: `macos/Sources/App/main.swift`, `scripts/build.sh`
3. **Docs** — AC-002
   - Files: `README.md`

## Public Surface
- none

## Test lock
- `macos/Tests/SingleInstanceTests.swift` sha256:41e931ea40b7624751fe8b1e850270b1161dfd3800b6c3ab4bad83dc2284ce23

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: fail — round 1 UI PASS; fixing bug UI-2 (both copies quit) and UI-1/5/6 docs
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 macos/Tests/SingleInstanceOrderTests.swift, docs/sdlc/design-system.md What: only a newer live copy quits (SingleInstance.yields), with its tests; the design system names the new ways into Settings. Why: UI review r1 UI-2 (two copies started together could both quit) and UI-1. Effect: run by test-shell.sh; probe of three simultaneous launches left exactly one copy each time.

## Open questions
-
