# 2026-12-11-m-remove-sentence-capitals
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-11-m-remove-sentence-capitals.md   (this feature's record for people)
Track: M   (sized up because: removal spans engine, FFI, Swift settings, backup, tests and docs; footprint: 30 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-11
Base: c2d5e3c
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: c2d5e3c tree d159133935571e4615c7c53b577d24a7d26f278a
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- FFI capital code: rust/ffi/src/lib.rs State fields capitalize/sentence/capital_word/capped, with_capital(), process() Key::Char/Backspace/Space arms, finish_word(), reset(), unit test a_very_long_word_gives_its_memory_back_when_it_ends
- keycode::is_sentence_mark (rust/ffi/src/keycode.rs:31) is used only for the tracker
- Keep vietkey_escaped_keys; only its doc mentions the capital

## Tasks
1. **Remove the capital from the engine and FFI** — AC-001
   - Files: `rust/engine/src/lib.rs`, `rust/engine/src/sentence.rs`, `rust/engine/tests/sentence.rs`, `rust/ffi/src/lib.rs`, `rust/ffi/src/keycode.rs`, `macos/Sources/Bridge/vietkey.h`, `rust/ffi/tests/capitalize.rs`, `rust/ffi/tests/corpus/capitalize_cases.tsv`, `rust/ffi/tests/escape_switch.rs`, `rust/ffi/tests/learned_marked.rs`, `rust/bench/tests/engine_allocs.rs`
2. **Remove the setting from the app, Settings and backups** — AC-001 AC-002 AC-003
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/System/SettingsBackup.swift`, `macos/Sources/System/SharedSettings.swift`, `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/InputMethod/InputKeyHandler.swift`, `macos/Tests/CapitalizeTests.swift`, `macos/Tests/NoSentenceCapitalTests.swift`, `macos/Tests/SettingsBackupTests.swift`, `macos/Tests/SharedSettingsTests.swift`, `macos/Tests/InputControllerTests.swift`, `macos/Tests/KeyProcessorTests.swift`, `scripts/test-shell.sh`
3. **Docs** — AC-004
   - Files: `README.md`, `docs/sdlc/design-system.md`, `knowledge/gotchas/input-method-word-ends.md`, `knowledge/index.md`, `CHANGELOG.md`, `docs/sdlc/todo.md`

## Public Surface
- export `vietkey_set_capitalize_sentences` — AC-001

## Test lock
- `macos/Tests/NoSentenceCapitalTests.swift` sha256:3d9ce83970fe2973f503c7f9920b61d1fed5a5a1bbc9267f6d9162cf51a349ba
- `macos/Tests/SettingsBackupTests.swift` sha256:666e89d153a7a05c285a609569f8d60e9f9579615894ecac21ff59cbbf22facc

## Gate log
- 2026-12-11 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-11 Stage 2: pass
- 2026-12-11 Stage 3: pass — code PASS, UI PASS (1 medium fixed)

## Deviations
-

## Open questions
-
