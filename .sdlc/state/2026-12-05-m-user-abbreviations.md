# 2026-12-05-m-user-abbreviations
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-05-m-user-abbreviations.md   (this feature's record for people)
Track: M   (sized up because: engine, C ABI, store, Settings sheet and docs; footprint: 16 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-05
Base: ad85966
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: ad85966 tree 5a0cb23687e33cc4677351244bd7a27a7372741a
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Engine is rebuilt per word (State::end_word → Engine::with_method), so the user list lives in the FFI State and is passed to Engine::end_word_with; Engine::end_word keeps the built-ins for the CLI and corpora.
- Follow LearnedWords (AppState.swift) for the file store: folder 0700, file 0600, atomic write; apply to the engine first, write second, roll the engine back on a failed write.
- No SwiftUI macros (@State) with the Command Line Tools: the sheet's draft fields live in an ObservableObject; present it like RememberedAppsSheet.
- Key path change: finish_word now consults the user list; rust/ffi/tests/performance.rs runs in cargo test and is the latency measurement.

## Tasks
1. **Engine Abbreviations type** — AC-001 AC-002
   - Files: `rust/engine/src/abbreviations.rs`, `rust/engine/src/buffer.rs`, `rust/engine/src/lib.rs`, `rust/engine/tests/user_abbreviations.rs`
2. **C ABI** — AC-003
   - Files: `rust/ffi/src/lib.rs`, `macos/Sources/Bridge/vietkey.h`, `rust/ffi/tests/abbreviations.rs`
3. **Store in AppState** — AC-004 AC-005 AC-006
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/App/main.swift`, `macos/Tests/AbbreviationsTests.swift`, `scripts/test-shell.sh`
4. **Editor sheet** — AC-007
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/LocalizationTests.swift`
5. **Docs** — AC-007
   - Files: `README.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`, `docs/sdlc/todo.md`

## Public Surface
- export `Abbreviations` — AC-001
- export `vietkey_set_abbreviations` — AC-003
- export `vietkey_builtin_abbreviations` — AC-003

## Test lock
- `macos/Tests/AbbreviationsTests.swift` sha256:9cb9df818fec0cb018d6bff35dcd074c083d550157f8050513febd8c5e4dc787
- `rust/engine/tests/user_abbreviations.rs` sha256:940e72464c9b439b9e3393298d0e5188ac4430c278711752873f34047aec89cc
- `rust/ffi/tests/abbreviations.rs` sha256:f1e74e04fc356da5540a28b1231b4316eabbde7703ffecdad6d16adf58613c1d

## Gate log
- 2026-12-05 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-05 hand check: Typing pane and sheet rendered in en and vi with a long expansion and an import problem; scripts/test-shell.sh exit 0
- 2026-12-05 Stage 2: pass
- 2026-12-05 review: ran code, ui (Public Surface not none; areas.ui), not asked: low risk
- 2026-12-05 Stage 2: pass
- 2026-12-05 Stage 2: pass
- 2026-12-05 Stage 2: pass
- 2026-12-05 Stage 3: pass

## Deviations
- 2026-12-05 rust/ffi/src/lib.rs What: added vietkey_check_abbreviations, which parses without applying. Why: Import must report the bad line of the imported file without touching the live list, and parsing stays in the engine (Constitution § I). Effect: one more C function, tested by AbbreviationsTests importAndExport.
- 2026-12-05 test-change macos/Tests/AbbreviationsTests.swift What: built-in count 17 → 16, and x added to the test's keycode map. Why: the test was wrong: abbreviations.tsv has 16 entries plus a header line, and importAndExport types xx. Effect: same assertions, correct values.
- 2026-12-05 scripts/test-localization.sh What: the coverage check now scans TextField placeholders too. Why: the sheet's Shortcut and Expansion fields are localized by SwiftUI, and the check would otherwise call their Vietnamese entries unused. Effect: a wider coverage check; no product change.
- 2026-12-05 test-change rust/engine/tests/user_abbreviations.rs What: control characters (NUL, escape) in an expansion are refused, and a blank line holding a tab is skipped. Why: review CR-4 and CR-2: a NUL hid text from validation, and a control character is never meant to be typed into an app. Effect: stricter AC-001.
- 2026-12-05 test-change macos/Tests/AbbreviationsTests.swift What: CRLF and blank-tab-line imports, a NUL in an import or an entry, clearing the sheet's notices, and the abbreviations.tsv.bak kept before a bad file is overwritten. Why: review CR-1 to CR-4 and UR-6. Effect: AC-005 and AC-006 cover those cases.
- 2026-12-05 rust/ffi/src/lib.rs What: vietkey_check_abbreviations is replaced by vietkey_normalize_abbreviations(bytes, len, &line), which returns the engine's parsed list as LF-only TSV. Why: review CR-1, CR-2 and CR-4 share one cause: Swift re-parsed text the engine had parsed, and a C string hid everything after a NUL. Effect: Swift only splits text the engine has already parsed; new test rust/ffi/tests/abbreviations_normalize.rs.
- 2026-12-05 test-change rust/engine/tests/user_abbreviations.rs What: a leading UTF-8 BOM is skipped. Why: review CR2-8: Notepad and Excel files start with one. Effect: AC-001 accepts BOM files.
- 2026-12-05 test-change macos/Tests/AbbreviationsTests.swift What: the lasting file problem survives a refused entry or import and the sheet closing (unreadable and not saved), a deleted bad file doesn't block edits, an older .bak is kept, and # or embedded-newline entries are refused. Why: review round 2 CR2-1/UR-10, CR2-2, CR2-3 and CR2-4. Effect: AC-005 and AC-006 cover those cases.

## Open questions
-
