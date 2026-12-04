# 2026-12-04-m-ffi-panic-safety
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-ffi-panic-safety.md   (this feature's record for people)
Track: M   (sized up because: 5 files across ffi, workspace manifest and build scripts; footprint: 5 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: 285f9eb
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 285f9eb tree a6997db13df754a99f33de216c8444b80e125b4e
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- guard needs panic=unwind: rust/Cargo.toml [profile.release]

## Tasks
1. **Guard every exported FFI function** — AC-001
   - Files: `rust/ffi/src/lib.rs`
2. **Release profile** — AC-002
   - Files: `rust/Cargo.toml`, `rust/ffi/tests/release_profile.rs`
3. **Locked release builds** — AC-003
   - Files: `scripts/build.sh`, `scripts/test-universal.sh`

## Public Surface
- none

## Test lock
- `rust/ffi/src/lib.rs` sha256:3f1aec311bce8e0c88f9bf7eb0469097f60d4092f18fd6e936386630fc8b7039
- `rust/ffi/tests/release_profile.rs` sha256:07f99e467450a4248d0e94a431f7beeb34198d8b4167b7c11380d8ac70695d43
- `scripts/test-universal.sh` sha256:92b906b734e387db7aa63dd0dc27a2ffc1722fdd48db46a6f22ea391f0488c97

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-04 test-change rust/ffi/src/lib.rs What: AC-001's test moved out of lib.rs into rust/ffi/src/panic_guard_tests.rs, and its Run command now fails when the test is not found. Why: the test needs the private guarded helper, so it lived in lib.rs, the file the fix edits; red --at copies the whole file, fix included, so it could never show red.

## Open questions
-
