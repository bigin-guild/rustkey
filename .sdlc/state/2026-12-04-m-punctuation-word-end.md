# 2026-12-04-m-punctuation-word-end
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-punctuation-word-end.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 4 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 9bee046
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 9bee046 tree a0e92c36646ddf850da25272e70a23286a810118
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- vietkey_process_key (rust/ffi/src/lib.rs) returns pass_through after end_word for any keycode key_for maps to None; the Space/Enter branch holds the learned/abbreviation/restore step to reuse
- US keycodes: digits 18 19 20 21 23 22 26 28 25 29; - 27, = 24, [ 33, ] 30, \ 42, ; 41, apostrophe 39, comma 43, period 47, slash 44, grave 50

## Tasks
1. **Word-break keys in the C ABI** — AC-001 AC-002 AC-003
   - Files: `rust/ffi/src/lib.rs`, `rust/ffi/src/keycode.rs`
2. **Tests and docs** — AC-001 AC-002 AC-003
   - Files: `rust/ffi/tests/punctuation.rs`, `README.md`

## Public Surface
- none

## Test lock
- `rust/ffi/tests/punctuation.rs` sha256:9fa0ed53bb469807c46ed91c19b2bf08fd82b91a56d2f25273dff153820c6cd9

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
-

## Open questions
-
