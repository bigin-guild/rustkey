# 2026-12-07-m-smooth-caret
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-07-m-smooth-caret.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 6 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-07
Base: 7f92adf
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 7f92adf tree f8362a3e3de22e96d919e6d309a1b7f3bc06307d
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- kept must be computed before state.shown is overwritten: rust/ffi/src/lib.rs:549,571,592,618
- Chromium select path: macos/Sources/Input/TextInjector.swift:21

## Tasks
1. **kept in the FFI result** — AC-001
   - Files: `rust/ffi/src/lib.rs`, `macos/Sources/Bridge/vietkey.h`, `rust/ffi/tests/caret.rs`
2. **Shell retypes only the changed tail** — AC-002 AC-003 AC-004
   - Files: `macos/Sources/Input/InjectionStrategy.swift`, `macos/Sources/Input/TextInjector.swift`, `macos/Sources/Input/KeyProcessor.swift`, `macos/Tests/InjectionStrategyTests.swift`
3. **Changelog** — AC-004
   - Files: `CHANGELOG.md`

## Public Surface
- export `VietkeyResult.kept` — AC-001

## Test lock
- `macos/Tests/InjectionStrategyTests.swift` sha256:64f8edc1f385a366ea296e939f8efe57ea041715b341e7172233f9ea50d323b7
- `rust/ffi/tests/caret.rs` sha256:6a35a6335bf0691fce865ac58cedb93a09693ace41bf38f08589fb325f81e647

## Gate log
- 2026-12-07 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-07 perf: engine_speed (release, --test-threads=1) passes the 85 ns bound 3/3 on the M4; engine_allocs passes
- 2026-12-07 Stage 2: pass
- 2026-12-07 review: ran code, ui (Public Surface not none; diff touches areas.ui), not asked: low risk
- 2026-12-07 Stage 2: pass
- 2026-12-07 AC-004 manual: user confirmed in TextEdit with the rebuilt app
- 2026-12-07 Stage 3: pass

## Deviations
- 2026-12-07 README.md What: one line in Injection strategies on retyping only the changed letters. Why: the UI review found the README silent on it (Definition of Done: docs updated). Effect: docs only.

## Open questions
-
