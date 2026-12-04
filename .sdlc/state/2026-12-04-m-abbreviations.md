# 2026-12-04-m-abbreviations
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-abbreviations.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 9 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: d14debd
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: d14debd tree 882ef7f9f13e38375505b7779852c79661f2e81b
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- Engine::end_word returns the text to type instead of the rendering; the abbreviation check must run before the raw != rendered guard — rust/engine/src/buffer.rs:60
- The FFI's Space/Enter branch already replaces with the returned text and passes the key — rust/ffi/src/lib.rs:180
- Shortcuts match the raw typed keys: a letter with a modifier is matched as its Telex keys (ddc), not its rendered letter (đc)

## Tasks
1. **Engine abbreviation expansion** — AC-001 AC-003
   - Files: `rust/engine/src/abbreviations.rs`, `rust/engine/data/abbreviations.tsv`, `rust/engine/src/lib.rs`, `rust/engine/src/buffer.rs`, `rust/engine/tests/abbreviations_corpus.rs`, `rust/engine/tests/corpus/abbreviations.tsv`, `rust/engine/tests/cli.rs`
2. **FFI word-end expansion** — AC-002
   - Files: `rust/ffi/tests/ffi.rs`
3. **Docs** — AC-001
   - Files: `README.md`

## Public Surface
- none

## Test lock
- `rust/engine/tests/abbreviations_corpus.rs` sha256:5fbd354aeb2fcba9ca123009456222623b9b7c298f9f9496fe3870a387b831c0
- `rust/engine/tests/cli.rs` sha256:f6a8803fce288c8a0de6e3746ed861d1400584005eb0ddb7f3e9c3096512c1f8
- `rust/ffi/tests/ffi.rs` sha256:e8c0225f4f18e44aa114754cdcd61b173066653f9c2484000ad94dd2f51cf72e

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
-

## Open questions
-
