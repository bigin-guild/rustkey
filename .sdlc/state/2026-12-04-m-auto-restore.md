# 2026-12-04-m-auto-restore
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-auto-restore.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 15 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 714148e
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 714148e tree e5c81569c72a892e85c76a457b78e95e5e0b0045
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- Engine: Engine::end_word() returns the typed keys to restore, or None; press(Space/Enter) still clears without that decision — rust/engine/src/buffer.rs:52
- The FFI's shown is the app-side rendering; its char count is the backspace count for any replacement — rust/ffi/src/lib.rs:44
- The Swift shell must return false (let the key through) after injecting a REPLACE_AND_PASS — macos/Sources/Input/KeyProcessor.swift:7
- The FFI header is hand-maintained, not generated: add the enum value in macos/Sources/Bridge/vietkey.h
- Recurring defect to guard: the shell must not swallow the ending key when a restore is injected — docs/sdlc/recurring-defects.md

## Tasks
1. **Engine auto-restore decision and word lists** — AC-001 AC-002 AC-003 AC-004 AC-006
   - Files: `rust/engine/src/auto_restore.rs`, `rust/engine/data/english_words.txt`, `rust/engine/src/telex.rs`, `rust/engine/src/buffer.rs`, `rust/engine/src/lib.rs`, `rust/engine/src/bin/rustkey.rs`, `rust/engine/tests/corpus/auto_restore_cases.tsv`, `rust/engine/tests/auto_restore_corpus.rs`, `rust/engine/tests/cli.rs`, `rust/engine/tests/corpus/known_limitations.tsv`
2. **FFI and shell restore at word end** — AC-005
   - Files: `rust/ffi/src/lib.rs`, `rust/ffi/tests/ffi.rs`, `macos/Sources/Bridge/vietkey.h`, `macos/Sources/Input/KeyProcessor.swift`
3. **Docs** — AC-001 AC-003
   - Files: `README.md`

## Public Surface
- export `Engine::end_word` — AC-001 AC-003 AC-004 AC-005 AC-006
- export `VietkeyAction::ReplaceAndPass` — AC-005

## Test lock
- `rust/engine/tests/auto_restore_corpus.rs` sha256:b7dc616d8a50b4f85faff2a0a77a79f863a17ea262a6b5875b250193204e21e0
- `rust/engine/tests/cli.rs` sha256:61222f9d444e41fa7a96d21c65add8533c9097f33e4415e42b75955b6bb3b8a2
- `rust/ffi/tests/ffi.rs` sha256:5364c7158832574377a5918723a3dad4ee1542568b47615d1a9af4e91444a456

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran code, UI (public surface; areas.ui), not asked: low risk
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 test-change rust/engine/tests/auto_restore_corpus.rs What: AC-004 asserts end_word() is None instead of falling back to the shown word, and AC-002's rows now transform. Why: the round-1 review found the rows could not fail on a broken restore: an unchanged word falls back to the same string. Effect: AC-004 proves no replacement is asked for; AC-002 exercises the phonotactic rule.
- 2026-12-04 test-change rust/engine/tests/cli.rs What: AC-006 now runs 'rustkey type text' with no trailing space. Why: the round-2 review found the final-word restore the CLI gained was untested. Effect: the no-terminator path is covered and fails at Base with tẽt.

## Open questions
-
