# 2026-12-04-m-idle-memory-budget
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-idle-memory-budget.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 4 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: d366f21
Owner: tam.mai@bigin.vn
Tool: claude-code
Verified: d366f21 tree dad72a52810f22636262baee0ea9c4fbb1a75c96
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- SwiftUI's runtime costs about 10 MB once the first hosting view exists: an empty menu-bar app is 6.2 MB, 16 MB with a hidden SwiftUI form; a trial build with Settings built on first open measured 8.4 MB idle
- make test-memory refuses while another Rustkey runs: quit the user's copy before running it, relaunch after

## Tasks
1. **Build Settings on first open** — AC-001 AC-002
   - Files: `macos/Sources/App/main.swift`
2. **Idle memory check** — AC-001
   - Files: `scripts/test-memory.sh`, `Makefile`
3. **Constitution §IV defines the idle footprint** — AC-001
   - Files: `docs/sdlc/constitution.md`

## Public Surface
- none

## Test lock
- `scripts/test-memory.sh` sha256:f424bafd5b35697a1070b6335dc2a4422f520ada7153099fbe36194fe36c634d

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M; fixes 1 and 3 chosen by the user
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran UI (diff touches areas.ui macos/Sources/App/main.swift), not asked: low risk
- 2026-12-04 Stage 3: fail — UI review r1 PASS; fixing lows 1-2 (bugs in test-memory.sh this change wrote)
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 test-change scripts/test-memory.sh What: the footprint is parsed in the C locale, and the exit trap is set before the launch, with INT, TERM and HUP exiting through it. Why: UI review r1 lows 1-2: a comma-decimal locale misread 21.9M as 21504 KB, and an interrupt between launch and trap could leave the test copy running.
- 2026-12-04 README.md What: a paragraph on the idle memory budget and make test-memory. Why: Definition of Done asks for docs where behaviour changed. Effect: docs only.

## Open questions
-
