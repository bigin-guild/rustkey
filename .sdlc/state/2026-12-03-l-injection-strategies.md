# 2026-12-03-l-injection-strategies
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-03-l-injection-strategies.md   (this feature's record for people)
Track: L   (sized up because: four injection strategies, target pinning and a strategy test, across the shell; footprint: 9 files)
Risk: low   (shell-only injection policy; no auth, payments, secrets, PII, migration or public API; the FFI and engine are untouched)
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-03
Base: 4775b4b
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 4775b4b tree 9a09c0cbefbcbaa5403e1f59c916b21a2b821787
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- Current injection API: TextInjector.replace(backspaces:text:) -> Bool; KeyProcessor.process(keycode:flags:secure:) -> Bool; EventTapManager.handle calls it — macos/Sources/Input
- The FFI result is unchanged; the shell only chooses how to post the same backspaces and text
- CGEvent.postToPid delivers to an app; mark every posted event with TextInjector.marker so the tap ignores it
- Chrome and Terminal are installed; Word, Edge, Cốc Cốc, Adobe and Cursor are not, so their paths are mapping-tested only
- The mapping test runs with swiftc on macOS only (scripts/test-shell.sh); it is not a config package and does not run in Linux CI

## Tasks
1. **Strategy mapping and its Swift test** — AC-001
   - Files: `macos/Sources/Input/InjectionStrategy.swift`, `macos/Tests/InjectionStrategyTests.swift`, `scripts/test-shell.sh`
2. **Strategy execution, target pinning and app capture** — AC-002 AC-003 AC-005 AC-006
   - Files: `macos/Sources/Input/TextInjector.swift`, `macos/Sources/Input/KeyProcessor.swift`, `macos/Sources/Input/EventTapManager.swift`, `scripts/build.sh`
3. **Normal-path docs and build entry** — AC-004 AC-005
   - Files: `README.md`, `Makefile`

## Public Surface
- none

## Test lock
- `macos/Tests/InjectionStrategyTests.swift` sha256:f15e22fed135c1469f4647345caeb2030078d598d192d7591a1259047288986a

## Gate log
- 2026-12-03 Stage 1: pass — plan self-approved (L): each prd.md §7.2 requirement maps to an AC and back (pinning as AC-006, reviewed at code level); no open questions; decisions settled by §7.2, §9 and the installed apps; nothing beyond Week 4-5, nothing irreversible
- 2026-12-03 Stage 2: pass
- 2026-12-03 review: ran code, ui (L; areas.ui), self-chosen: L
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 test-change macos/Tests/InjectionStrategyTests.swift What: added cap and decision-budget cases. Why: review H1 and M1; the fallback and the 1 ms decision budget needed tests. Effect: the locked test file grows; no assertion was weakened.
- 2026-12-04 Adobe retry What: Adobe is mapped to slow per-character without the retry prd.md §7.2 names. Why: a blind second post risks duplicates because there is no feedback signal without reading the target's text (privacy §9). Effect: Adobe gets slower keys; a verified retry needs a feedback path and is ticketed.

## Open questions
-
