# Your own abbreviations

## Why

**Request (verbatim):** "immplement likely worth building list and worth considering list". This is item 1 of the competitor gap list in `docs/sdlc/todo.md`: user-editable abbreviations with import and export.

Rustkey expands a fixed list of 17 built-in shortcuts (`vn` → Việt Nam). All five competitors checked (OpenKey, XKey, PHTV, EVKey, Gõ Nhanh) let users add their own, and prd.md § 7.4 lists *gõ tắt* among the Settings. A user who writes `ck` for something other than "chồng", or wants `bc` → "báo cáo", has no way to do it today.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The editable list *starts as* the built-in list. The user can change or remove any entry, and Restore Defaults brings the built-ins back | User entries layered over a fixed built-in list | A built-in shortcut the user doesn't want (`ck`, `mk`) could otherwise never be turned off |
| The list is stored as `~/Library/Application Support/Rustkey/abbreviations.tsv` (folder 0700, file 0600, atomic write). The format is the built-in file's: `shortcut<TAB>expansion`, with `#` comments and blank lines skipped. No file means the built-in list, and nothing is written until the user changes something | UserDefaults; JSON | The same format imports, exports and seeds from `rust/engine/data/abbreviations.tsv`. A file sits beside `learned_words.txt` |
| Parsing and validation live in the engine (`Abbreviations::parse`), and the shell hands it the text through `vietkey_set_abbreviations`. A rule is 1–32 ASCII letters or digits for the shortcut, and 1–500 characters with no tab for the expansion. A repeated shortcut is an error. The first bad line's number comes back and nothing changes | Validating in Swift | Constitution § I: abbreviation logic stays in the pure engine. One parser serves the file at launch, edits and imports |
| A change is applied to the engine first and then written to the file. If the write fails, the engine gets the previous list back and Settings says so | Writing first | The recurring defect "a file-backed store swallows write errors": memory never claims what the disk lacks |
| A file that fails to parse at launch leaves the built-in list active and the file untouched. Settings shows which line is wrong | Deleting or rewriting the bad file | The user's own text is never thrown away by Rustkey |
| Import merges: an imported shortcut replaces the same shortcut in the list, and the others are added. Export writes the whole list as TSV | Import replaces the whole list | An import from a friend's file shouldn't wipe the user's own |
| Matching stays as it is: the exact keys typed, case-sensitive, checked when the word ends, before English restore | Case-insensitive matching | It is the built-in behaviour users already have. Changing it is a separate decision |
| Editing is a sheet from Settings → Typing → Abbreviations, like Remembered apps. Each row shows its shortcut and expansion with Remove. Below the list are two fields and Add, where adding an existing shortcut replaces its expansion. The sheet also has Import…, Export…, Restore Defaults and Done | A sixth Settings tab | Five tabs already fill the 380 pt toolbar. The sheet pattern exists |
| Abbreviations are settings the user typed into Settings, not text typed in apps: § III's limits on typed text don't apply to them | — | Recorded so a reviewer doesn't read the file as persisted typing |

## Acceptance criteria

- **AC-001** Given abbreviation text, when the engine parses it, then valid lines become rules and `#` comments and blank lines are skipped. A shortcut outside 1–32 ASCII letters or digits, an empty or over-500-character expansion, a tab in the expansion, or a repeated shortcut is refused with that line's number.
- **AC-002** Given a user list, when a word ends, then a shortcut in the list expands to its expansion, and a built-in shortcut missing from the list doesn't expand. With no user list set, the built-in list applies as before.
- **AC-003** Given the C ABI, then `vietkey_set_abbreviations` applies valid text and returns 0. Invalid text returns the first bad line's number and keeps the previous list. Null returns -1. `vietkey_builtin_abbreviations` returns the built-in TSV.
- **AC-004** Given Settings, when the user adds, replaces, removes or restores the defaults, then the engine uses the new list at once and a later launch reads it back from `abbreviations.tsv` (file 0600). No file is written before the first change.
- **AC-005** Given Import…, then a valid file merges, with the file's shortcut winning. An invalid file shows its bad line and changes nothing. Export… writes TSV that imports back to the same list.
- **AC-006** Given the file can't be written, then the previous list stays in the engine and in Settings, and Settings shows that it wasn't saved. Given a file that fails to parse at launch, the built-in list is active and Settings names the bad line.
- **AC-007** Given Settings → Typing, then an "Abbreviations" section shows the count and Edit…, and the sheet holds the list, the add fields, Import…, Export…, Restore Defaults and Done, in English and Vietnamese. All of it fits without scrolling.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/user_abbreviations.rs › ac_001_parse_and_validate | `cargo test --manifest-path rust/engine/Cargo.toml --test user_abbreviations ac_001` |
| AC-002 | rust/engine/tests/user_abbreviations.rs › ac_002_user_list_replaces_builtin | `cargo test --manifest-path rust/engine/Cargo.toml --test user_abbreviations ac_002` |
| AC-003 | rust/ffi/tests/abbreviations.rs › ac_003_set_and_builtin | `cargo test --manifest-path rust/ffi/Cargo.toml --test abbreviations ac_003` |
| AC-004 | macos/Tests/AbbreviationsTests.swift › editsPersist | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources $test_support macos/Tests/AbbreviationsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/abbreviations-tests && rust/target/abbreviations-tests editsPersist` |
| AC-005 | macos/Tests/AbbreviationsTests.swift › importAndExport | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources $test_support macos/Tests/AbbreviationsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/abbreviations-tests && rust/target/abbreviations-tests importAndExport` |
| AC-006 | macos/Tests/AbbreviationsTests.swift › failuresKeepTheList | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources $test_support macos/Tests/AbbreviationsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/abbreviations-tests && rust/target/abbreviations-tests failuresKeepTheList` |
| AC-007 | manual | The sheet's layout is SwiftUI drawing that no test can measure off-screen. Typing pane and sheet rendered in en and vi and checked by eye; the copy is covered by `scripts/test-localization.sh`, and `SettingsWindowTests` checks the panes fit |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README § Abbreviations and § Uninstall, design-system.md (Typing tab, Vietnamese terms), CHANGELOG; no privacy claim changed (the list is settings, not typed text)
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — Typing pane and sheet rendered in en and vi, with a selected row, a long shortcut and an import problem, and checked by eye; typing a shortcut in an app is covered end to end through the C ABI (AbbreviationsTests)

## Must never break

- The built-in shortcuts keep expanding for a user who never opens the editor (`abbreviations_corpus`).
- A shortcut still wins over English restore, and a word that isn't a shortcut is untouched.
- Learned words still restore first at word end.
- Every user-visible string has a Vietnamese entry; every Settings pane fits without scrolling.
- Nothing typed in an app is written to disk.

## Failure modes

- Persisted data read back: a hand-edited or corrupt `abbreviations.tsv` is parsed like user input (AC-006). Rustkey never crashes on it and never rewrites it unasked.
- I/O error on write: the previous list stays and the user is told (AC-006).
- Untrusted input: an imported file is parsed by the same validator. An expansion is bounded at 500 characters so one word end can't flood the field, and longer replacements use the injection paths' existing 100 ms bound.

## Out of scope

- Case-insensitive or capital-following shortcuts (`VN` → `VIỆT NAM`), dynamic snippets (date, clipboard), and abbreviations in English mode.

## Review

**What fired:** Code (Public Surface lists new exports, and the diff is over 5 source files) and UI (`macos/Sources/**`). Security didn't fire: risk is low, and an imported file reaches only the parser, never a shell, a path or a database. Both ran without asking (low risk). The user granted round 3 past the 2-round cap.

**Round 1.** The code review used the built-in `code-review high`, with my ratings. The UI review used `sdlc:ui-reviewer`.
- Code highs, fixed:
  - CR-1: a CRLF file split wrongly in Swift.
  - CR-3: a bad file was overwritten by the next edit.
  - CR-4: text after a NUL got past validation, since a C string stops there.
- Code mediums, fixed:
  - CR-2: a blank line holding a tab was refused.
  - CR-5: Return closed the sheet.
  - CR-6: -1 was shown as a line number.
- Class fix for CR-1, CR-2 and CR-4: Swift no longer parses. `vietkey_normalize_abbreviations(bytes, len, &line)` returns the engine's parsed list, and the engine now refuses control characters in an expansion.
- UI high UR-1 (a custom spacing value), fixed. Mediums and lows UR-2 to UR-8, fixed: Return adds, `List(selection:)`, one shared 80 pt width, one Vietnamese term ("từ tắt"), the pane footer shows only file problems, and a warning alert. UR-9 was an evidence gap only.

**Round 2.** `sdlc:code-reviewer` FAIL, `sdlc:ui-reviewer` PASS.
- CR2-1 = UR-10 (high): one field held both the lasting file problem and the sheet's notices, so closing the sheet hid "can't be read" or "not saved". Fixed: `AbbreviationStore.lastingProblem` is the single owner, and closing the sheet restores it.
- Also fixed:
  - CR2-2: a deleted bad file blocked every edit.
  - CR2-3: a `#` shortcut or a pasted line break was silently dropped or split; `replace` now refuses a list that doesn't round-trip.
  - CR2-4: an older `.bak` was deleted.
  - CR2-6: Return dropped a half-typed entry.
  - CR2-7: the normalize buffer's lifetime is now documented.
  - CR2-8: a BOM file was refused.
  - CR2-9: a stale doc comment.
  - UR-11: a stale selection.
- CR2-5's assert was removed in round 3 (CR3-1), because `-O` builds compile it out.

**Round 3.** `sdlc:code-reviewer` PASS. CR3-4 (a leftover alias) was fixed in passing.

**Tickets** (in `docs/sdlc/todo.md`):
- CR3-2: when a save fails while the file is unreadable, "not saved" replaces the bad-line message.
- CR3-3: the refusal for a pasted line break doesn't name the line break.
- CR2-10: Public Surface doesn't list `vietkey_normalize_abbreviations`, which replaced the planned check function (see Deviations).

**Drift:** recorded in Deviations:
- the check, then normalize, C function;
- the TextField scan in `scripts/test-localization.sh`;
- three test changes, each red again at Base.

**Manual check (AC-007):** the Typing pane and the sheet were rendered in en and vi in the light appearance and checked by eye. `scripts/test-shell.sh` passes. `rust/ffi/tests/performance.rs` (the key-path latency check) passes in `cargo test` with the user list on the word-end path.

**Lessons filed:** [knowledge/gotchas/swift-text-across-the-ffi.md](../../../knowledge/gotchas/swift-text-across-the-ffi.md). Three recurring defects were added to `docs/sdlc/recurring-defects.md`.
