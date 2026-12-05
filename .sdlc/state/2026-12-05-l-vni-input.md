# 2026-12-05-l-vni-input
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-05-l-vni-input.md   (this feature's record for people)
Track: L   (sized up because: engine method and VNI rules, FFI setting and digit keys, Settings picker, CLI, docs; footprint: 17 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-05
Base: 4342b89
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 4342b89 tree 914b604308293883473add5f9986c284676170c4
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
-

## Tasks
1. **VNI in the engine** — AC-001 AC-002 AC-003 AC-004 AC-005 AC-006 AC-007 AC-010
   - Files: `rust/engine/src/lib.rs`, `rust/engine/src/buffer.rs`, `rust/engine/src/telex.rs`, `rust/engine/src/telex/vni.rs`, `rust/engine/tests/vni_corpus.rs`, `rust/engine/tests/corpus/vni_cases.tsv`
2. **FFI input method and VNI digits** — AC-008
   - Files: `rust/ffi/src/lib.rs`, `rust/ffi/src/keycode.rs`, `rust/ffi/tests/vni.rs`, `macos/Sources/Bridge/vietkey.h`
3. **Settings input method** — AC-009
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/App/SettingsView.swift`, `macos/Tests/InputMethodTests.swift`, `scripts/test-shell.sh`
4. **CLI and docs** — AC-001
   - Files: `rust/engine/src/bin/rustkey.rs`, `rust/engine/tests/cli.rs`, `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- export `InputMethod` — AC-001
- export `Engine::with_method` — AC-001
- export `vietkey_set_input_method` — AC-008

## Test lock
- `macos/Tests/InputMethodTests.swift` sha256:4d61a64d23c5fc301a8276a1be510336c058b2157dd25c1bd6b96533e7198d7a
- `rust/engine/tests/vni_corpus.rs` sha256:2a4a2d63e77bbe150de17fcde53e2877798c5a5264336536153bb343614c21c4
- `rust/ffi/tests/vni.rs` sha256:617e7b8263a1788dbf737fce728006f8bbf1700de3bf285a56f218a49e54f42a

## Gate log
- 2026-12-05 Stage 1: pass — plan checked against the request and PRD § 5.2; no doubt left, not stopped for approval (low risk)
- 2026-12-05 Stage 2: pass
- 2026-12-05 review: ran code (Public Surface: InputMethod, Engine::with_method, vietkey_set_input_method) and UI (areas.ui); security did not fire, not asked: low risk. Hand check: CLI --vni, Typing pane rendered off-screen

## Deviations
- 2026-12-05 Review round 1 fixes: VNI word end keeps a 0 or a later undo digit (only a doubled digit is dropped); tone clear/undo keys go with a letter so Backspace removes them; horn and breve need a Vietnamese final; Shift+digit ends the word on the no-layout fallback; CLI type --vni with no keys; About, cask, README and CHANGELOG name VNI.
- 2026-12-05 test-change rust/engine/tests/vni_corpus.rs What: added ac_007_backspace_takes_its_digits and corpus rows (ob7, ab8, win10, abc100, test11, d9a9, a8n8, vie65t6). Why: code review R1-1..R1-3 and R1-7 found word-end and Backspace cases the corpus missed.
- 2026-12-05 test-change rust/ffi/tests/vni.rs What: Shift+1 through vietkey_process_char with no layout data (ch 0). Why: review R1-4 / U-M1, the shell's only entry point skipped the Shift check.
- 2026-12-05 scripts/cask.sh What: the Homebrew description names Telex and VNI. Why: UI review U-M2, the description said Telex only. Effect: the next cask published lists VNI.
- 2026-12-05 test-change rust/engine/tests/vni_corpus.rs What: ac_007_backspace_takes_its_digits adds a66 and d99 and checks Escape after Backspace too. Why: code review R2-1, an undone mark's first key stayed after Backspace.
- 2026-12-05 Review round 2 fix: an undone VNI mark's key moves to the digit that undid it, so Backspace and Escape drop it (R2-1). R2-2 (a11y -> a1y, win11 -> win1) is AC-007 as accepted. R2-3 comment reworded.
- 2026-12-05 test-change rust/engine/tests/vni_corpus.rs What: ac_007_backspace_takes_its_digits adds uo7n7, thuo7ng7, a866, a6106. Why: code review R3-1, the undo moved only the last key of the first target letter.
- 2026-12-05 Review round 3 fix (R3-1): undoing a mark moves every key after each target letter's own key to the digit, covering a horn on two letters (uo7n7), a mark replaced before the undo (a866) and a tone cleared after the mark (a6106). R3-2 comment fixed.

## Open questions
-
