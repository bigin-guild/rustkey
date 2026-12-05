# Capital letter at the start of a sentence

## Why

**Request (verbatim):** "immplement likely worth building list and worth considering list". This is item 2 of the competitor gap list in `docs/sdlc/todo.md`: capitalize the first letter after `.`, `!`, `?` or Enter, off by default.

OpenKey, PHTV and Gõ Nhanh offer it, and people typing long Vietnamese messages expect it from phone keyboards. It extends the typing options in Settings (prd.md § 7.4).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A sentence starts after `.`, `!` or `?` followed by a space, or after Enter. More spaces or Enters keep it pending. Any other key clears it: a letter (which takes the capital), a digit, other punctuation, Backspace, an arrow, a click or app switch (a reset), a modifier chord, Secure Input or English mode | Capitalizing right after the mark; guessing at the start of a field | `3.5`, `e.g.x` and file names stay as typed. After a reset Rustkey can't see what precedes the caret, so it doesn't guess |
| The capital applies to the word's *output*: its first letter is uppercased in what is shown, in an abbreviation's expansion, in an English restore and in an Escape restore. The engine still gets the keys as typed | Uppercasing the key before the engine | `vn` still expands, at a sentence start, to "Việt Nam", `ko` to "Không", a learned word still matches, and `text` restores as "Text" |
| The tracker and `capitalize_first` live in the engine (`rustkey_engine::sentence`). The FFI feeds it what each key was | Tracking in Swift | Constitution § I: input logic stays in the pure engine |
| Escape still passes through when the screen already shows the keys typed, capital included | — | The recurring defect "a global key tap consumes a key with no work to do" |
| Backspace that empties a capitalized word makes the sentence start pending again | Dropping it | Retyping the first word of a sentence after a typo still gets its capital |
| Escape learns the keys typed, read from the new export `vietkey_escaped_keys`, not the text shown | Mapping the capital back inside `vietkey_add_learned_word` | `learned_words.txt` must hold what the engine matches after a relaunch; the shown text carries the sentence capital |
| Setting: Settings → Typing → "Capitalize sentences", off by default, stored as `rustkey.capitalizeSentences`, applied with `vietkey_set_capitalize_sentences` | On by default | All three competitors default it off; it changes what people type |

## Acceptance criteria

- **AC-001** Given the engine's sentence tracker, then `.`, `!` or `?` then Space, or Enter alone, makes the next word a sentence start, more spaces keep it, and any other key clears it. `capitalize_first` uppercases only a leading letter (`đi` → `Đi`, `1a` stays).
- **AC-002** Given the setting on, when a word starts after `.`/`!`/`?` and a space, or after Enter, then its first letter appears in capitals (`ddi. banj` → `đi. Bạn`, `xong⏎ok` → `xong⏎Ok`), and an already-capital letter stays as typed.
- **AC-003** Given the setting on, then no capital appears without the space (`3.5`), after a digit, comma or Backspace, after a reset, at the first word after launch, or in English mode. With the setting off, nothing changes anywhere.
- **AC-004** Given a capitalized word, then an abbreviation expands capitalized (`vn` → `Việt Nam`, `ko` → `Không`), an English word restores capitalized (`text` → `Text`), and Escape restores the keys capitalized. Escape still passes through when nothing would change, and Backspace that empties the word keeps the sentence start.
- **AC-005** Given Settings, then "Capitalize sentences" is off by default, a change persists across launches, and the engine gets it at launch.
- **AC-006** Given Settings → Typing, then a "Capitals" section holds the toggle and a footer saying when it applies, in English and Vietnamese, and the pane fits without scrolling.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/sentence.rs › ac_001_sentence_tracker | `cargo test --manifest-path rust/engine/Cargo.toml --test sentence ac_001` |
| AC-002 | rust/ffi/tests/capitalize.rs › ac_002_sentence_start_capitalizes | `cargo test --manifest-path rust/ffi/Cargo.toml --test capitalize ac_002` |
| AC-003 | rust/ffi/tests/capitalize.rs › ac_003_no_capital_elsewhere | `cargo test --manifest-path rust/ffi/Cargo.toml --test capitalize ac_003` |
| AC-004 | rust/ffi/tests/capitalize.rs › ac_004_capital_follows_the_word | `cargo test --manifest-path rust/ffi/Cargo.toml --test capitalize ac_004` |
| AC-005 | macos/Tests/CapitalizeTests.swift › main | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Tests/CapitalizeTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/capitalize-tests && rust/target/capitalize-tests` |
| AC-006 | manual | SwiftUI layout can't be measured off-screen. The Typing pane is rendered in en and vi and checked by eye; copy is covered by `scripts/test-localization.sh`, fit by `SettingsWindowTests` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README § Capital letters at a sentence start, design-system.md (Typing tab), CHANGELOG; no privacy claim changed (the escaped keys are cleared on the next key, as the restored word already was)
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the Typing pane rendered in en and vi and checked by eye; typing in a field is covered end to end through the C ABI against a model of the field (capitalize corpus, 23 rows plus the Escape-learning and keypad tests)

## Must never break

- With the setting off (the default), every key behaves exactly as before (all existing corpora and FFI tests).
- Escape is never consumed when there is nothing to restore.
- Secure Input and English mode never transform a key.
- The key-decision path stays inside its latency budget (`rust/ffi/tests/performance.rs`).

## Out of scope

- Capitals after other marks (`…`, `:`), after closing quotes or brackets (`đi.) bạn`), at the start of a text field, and in English mode; abbreviations recognising `e.g.`.
- Telling a sentence end from a period that isn't one: `...`, `TP. hcm` and `v.v. và` capitalize the next word. Rustkey sees keys, not the text before the caret, so it can't tell them apart reliably.
- Telling a Return that ends a paragraph from one that accepts a suggestion or runs a terminal command: the next word is capitalized after any Return. The setting is off by default for this reason.

## Review

**What fired:** Code (Public Surface lists new exports) and UI (`macos/Sources/**`). Security didn't fire: risk is low, and no input reaches a shell, a path or a database. Both ran without asking (low risk). The user granted round 3 past the 2-round cap.

**Round 1.** The code review used the built-in `code-review high`, with my ratings. The UI review used `sdlc:ui-reviewer` and passed.
- Code high CR-1, fixed: Escape on a capitalized word made the shell learn "Vieetj", which never matched the keys typed.
- Code lows:
  - CR-4, fixed: the keypad period didn't end a sentence.
  - CR-5, fixed: AC-005's test was misnamed.
  - CR-2 and CR-3, kept by design and written in Out of scope and the README: a period that isn't a sentence end (`...`, `TP.`), and a Return that accepts a suggestion or runs a command.
- UI mediums, fixed: the section had no "Capitals" header, and the footer had no verb. A UI low was taken too: the footer now says "Not at the start of a field."

**Round 2.** `sdlc:code-reviewer` FAIL. CR2-1 (high): the CR-1 fix lived only in the engine's memory. `learned_words.txt` still got the capitalized text, so the word stopped matching after a relaunch. Fixed: the new export `vietkey_escaped_keys` gives the shell the keys typed, and `KeyProcessor` learns those. The test re-inits the engine with the saved word.

**Round 3.** `sdlc:code-reviewer` PASS.
- CR3-1 (low), fixed: the escaped-keys buffer is cleared on the next key, like `text`.
- CR3-2 (low), fixed: a Decisions row names the export.
- CR3-3 (in passing) was not taken: the restore at a sentence start is already covered by the corpus row `ddi. text `.

**Drift:** recorded in Deviations:
- `KeyProcessor.swift`, which wasn't in the plan;
- three test changes, each shown red again at Base.

**Manual check (AC-006):** the Typing pane was rendered in en and vi in the light appearance and checked by eye. `scripts/test-shell.sh` passes. `rust/ffi/tests/performance.rs` (the key-path latency check) passes in `cargo test`.

**Lessons filed:** one recurring defect was added to `docs/sdlc/recurring-defects.md`: a display-only transform leaks into what the shell stores.
