# 2026-12-04-m-horn-reach-back
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-horn-reach-back.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 4 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 67498b9
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 67498b9 tree ecb036334fe40fb76cef54abe9c3b3723fc29ee5
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- telex::Word::press_w only looks at the last letter; the new w_targets reaches back to the vowel group with a fixed table, and complete_uo runs after every key press
- The cancel branch (aww, oww, uww) must keep its precedence over the reach-back

## Tasks
1. **w reaches the vowel group, uơ completes to ươ** — AC-001 AC-002
   - Files: `rust/engine/src/telex.rs`
2. **Corpus, tests and docs** — AC-001 AC-002
   - Files: `rust/engine/tests/horn_corpus.rs`, `rust/engine/tests/corpus/horn_cases.tsv`, `README.md`

## Public Surface
- none

## Test lock
- `rust/engine/tests/horn_corpus.rs` sha256:6a1264578d26f4c9e147888fb3d7c1b3eee86b43fd3c201aea5a71a29342454e

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-04 process rust/engine/src/telex.rs What: the code was written before the failing tests, then set aside (git checkout of the file) until the red step was recorded and restored unchanged after it. Why: an ordering slip in Build. Effect: AC-001 and AC-002 were still recorded red against the original telex.rs before the code returned.

## Open questions
-
