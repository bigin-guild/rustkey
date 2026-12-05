# 2026-12-05-m-sentence-capitals
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-05-m-sentence-capitals.md   (this feature's record for people)
Track: M   (sized up because: engine tracker, FFI key path, setting, Settings toggle, docs; footprint: 14 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-05
Base: 33e3842
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 33e3842 tree defdd447c635d107ba2624a2acc5883ed442cae3
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- process() in rust/ffi/src/lib.rs only sees keycode::Input; which punctuation ended the word is lost, so callers compute a sentence-mark flag from the keycode/char (US: 47 '.', Shift+18 '!', Shift+44 '?').
- vietkey_reset (clicks, app switch) must clear the pending sentence start; State::end_word runs at every word end and must not.
- Escape's pass-through check compares raw keys with what is shown: compare the capitalized raw keys when the word is capitalized.
- Key-path change: rust/ffi/tests/performance.rs is the latency measurement.

## Tasks
1. **Engine sentence tracker** — AC-001
   - Files: `rust/engine/src/sentence.rs`, `rust/engine/src/lib.rs`, `rust/engine/tests/sentence.rs`
2. **FFI capitals** — AC-002 AC-003 AC-004
   - Files: `rust/ffi/src/lib.rs`, `rust/ffi/src/keycode.rs`, `macos/Sources/Bridge/vietkey.h`, `rust/ffi/tests/capitalize.rs`, `rust/ffi/tests/corpus/capitalize_cases.tsv`
3. **Setting** — AC-005
   - Files: `macos/Sources/System/AppState.swift`, `macos/Tests/CapitalizeTests.swift`, `scripts/test-shell.sh`
4. **Typing pane toggle** — AC-006
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/LocalizationTests.swift`
5. **Docs** — AC-006
   - Files: `README.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`, `docs/sdlc/todo.md`

## Public Surface
- export `sentence` — AC-001
- export `vietkey_set_capitalize_sentences` — AC-005
- export `vietkey_escaped_keys` — AC-004
- config `rustkey.capitalizeSentences` — AC-005

## Test lock
- `macos/Tests/CapitalizeTests.swift` sha256:ff8037000235e6c353cd02f7f2e707bb536fa9d025a5519dc029ffcb4954f208
- `rust/engine/tests/sentence.rs` sha256:bd73f5f16973d553125eb905da4971480e1a6da2877a52056865717808e2c246
- `rust/ffi/tests/capitalize.rs` sha256:a2171e54c87a8fdfcc7575f586d4d897bcb8cb674bc177a11c84b4ab1ae9e610

## Gate log
- 2026-12-05 Stage 1: pass — plan not stopped for approval: low-risk M

## Deviations
- 2026-12-05 test-change rust/ffi/tests/corpus/capitalize_cases.tsv What: the three ac_004 rows that type a trailing space now expect it on screen. Why: the test was wrong: the space key is typed and shown. Effect: same assertions, correct values.
- 2026-12-05 test-change rust/ffi/tests/capitalize.rs What: Escape on a capitalized word then learning it, and the keypad period. Why: review CR-1 (a learned word kept its sentence capital and never matched again) and CR-4 (the keypad period didn't end a sentence). Effect: AC-002 and AC-004 cover those cases.
- 2026-12-05 test-change rust/ffi/tests/capitalize.rs What: the Escape learning test reads vietkey_escaped_keys and re-inits the engine with the saved word. Why: review CR2-1 (the capitalized text was saved to disk, so the word stopped matching after a relaunch). Effect: AC-004 covers the saved list.
- 2026-12-05 scope macos/Sources/Input/KeyProcessor.swift What: Escape learns the word from vietkey_escaped_keys instead of the text shown. Why: review CR2-1: the shown text carries the sentence capital, which was saved to learned_words.txt and never matched again. Effect: learned words are the keys typed, as before the feature.

## Open questions
-
