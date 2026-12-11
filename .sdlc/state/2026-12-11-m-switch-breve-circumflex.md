# 2026-12-11-m-switch-breve-circumflex
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-11-m-switch-breve-circumflex.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 6 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-11
Base: fb49243
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: fb49243 tree 49acfbcab18156556e31a70ec9a1542b7fdd78df
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: one engine rule and its corpus

## Handoff
- press_doubling's reach-back: rust/engine/src/telex.rs circumflex_target; w marks: w_targets
- measured on english_100k.txt: 11 words change, none of the 10k common; listed in known_limitations.tsv

## Tasks
1. **Switch rule and corpus** — AC-001 AC-002 AC-003 AC-004
   - Files: `rust/engine/src/telex.rs`, `rust/engine/tests/breve_circumflex_switch.rs`, `rust/engine/tests/corpus/breve_circumflex_switch.tsv`, `rust/engine/tests/corpus/known_limitations.tsv`
2. **Docs** — AC-001
   - Files: `README.md`, `CHANGELOG.md`

## Public Surface
- none

## Test lock
- `rust/engine/tests/breve_circumflex_switch.rs` sha256:f19e1b9c48829acd26576a38ccc725a377b64cb25a5a2c33f5ea7e7416c8d13d

## Gate log
- 2026-12-11 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-11 Stage 2: pass — no review: no trigger fired

## Deviations
-

## Open questions
-
