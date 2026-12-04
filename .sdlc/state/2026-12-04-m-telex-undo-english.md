# 2026-12-04-m-telex-undo-english
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-telex-undo-english.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 9 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 22290d1
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 22290d1 tree 60d0763fac1dd9ec5e77b18808fa8d92e6012404
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Word-end restore: rust/engine/src/buffer.rs end_word, the invalid-syllable branch builds 'typed' from raw minus run-of-three cancel keys

## Tasks
1. **Common-English check and the undo choice at word end** — AC-001 AC-002
   - Files: `rust/engine/src/buffer.rs`, `rust/engine/src/auto_restore.rs`, `rust/engine/data/english_common_10k.txt`
2. **Corpus and tests; rows that pinned the old behaviour** — AC-001 AC-002
   - Files: `rust/engine/tests/undo_english_corpus.rs`, `rust/engine/tests/corpus/undo_english.tsv`, `rust/engine/tests/corpus/double_letters.tsv`, `rust/engine/tests/corpus/known_limitations.tsv`
3. **Docs** — AC-001
   - Files: `README.md`, `ATTRIBUTION.md`

## Public Surface
- none

## Test lock
- `rust/engine/tests/undo_english_corpus.rs` sha256:c448ec65d043a1895060d84289caa17b89ac9db2ec11f12bcd1fad98d570f862

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
-

## Open questions
-
