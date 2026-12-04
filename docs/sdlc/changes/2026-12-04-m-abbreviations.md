# Gõ tắt (shortcut expansions)

## Why

**Request (verbatim):** "Gõ tắt (abbreviations), prd.md §5.2/§6.1: when a shortcut is typed and the word ends with Space, replace it with its expansion (e.g. `vn` → `Việt Nam`) from an embedded shortcut list; engine-side, TSV-tested, no user-editable file yet."

Typing Vietnamese chat shorthand currently leaves the shortcut on screen (`vn` stays `vn`). This change expands a shortcut when its word ends, so the shortcut becomes its full word (`vn` → `Việt Nam`) without a settings UI. It is the first cut of prd.md §5.2's abbreviations; the user-editable JSON file in `~/Library/Application Support/` is a later shell change.

**The user's words:** chose gõ tắt as the next feature from the roadmap.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Match the typed keys, checked before auto-restore and before the unchanged-word guard | Matching only when the rendering differs from the keys | A shortcut such as `vn` is unchanged by Telex; without this order it would never expand |
| Expand from an embedded TSV compiled with `include_str!` | Loading a JSON file at startup | The engine must not touch the filesystem (constitution § I); the user-editable file is later shell work |
| Replace the shown word and let the user's own ending key through (`ReplaceAndPass`) | Injecting the expansion plus a space | Reuses the action auto-restore added; app semantics stay and nothing extra is typed |
| Shortcuts are two or more letters and are checked to render unchanged by Telex | Single-letter keys such as `k` or `j` | Single letters are ordinary typing and would be eaten at every word end |
| An exact shortcut wins over an English word of the same keys | Letting auto-restore decide | The list avoids words the English list carries; an exact shortcut is the user's explicit intent |

**Bug:** not a bug.

**Proposals not asked for:** none. A user-editable file, case variants and multi-word shortcuts are out of scope.

## Acceptance criteria

- **AC-001** prd.md §5.2: Given a shortcut on the embedded list (`vn`, `ny`, `mn`), when the user ends the word with Space or Enter, then the word is replaced by its expansion.
- **AC-002** prd.md §4: Given a shortcut, when the ending key arrives, then the C ABI reports `backspaces` for the shown word and the expansion as `text`, and the shell lets the ending key through.
- **AC-003** prd.md §5.2: Given `rustkey type "vn"` on the CLI, then the output is `Việt Nam`, visible without the GUI.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/abbreviations_corpus.rs` › `ac_001_listed_shortcuts_expand` | `cargo test --manifest-path rust/engine/Cargo.toml --test abbreviations_corpus ac_001` |
| AC-002 | `rust/ffi/tests/ffi.rs` › `abbreviation_expands_at_word_end` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi abbreviation_expands` |
| AC-003 | `rust/engine/tests/cli.rs` › `type_expands_a_shortcut` | `cargo test --manifest-path rust/engine/Cargo.toml --test cli type_expands` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's "Abbreviations" section; `rust/engine/data/abbreviations.tsv`
- [x] The change's record links the PRD section it implements — AC-001 and AC-003 cite prd.md §5.2; AC-002 cites §4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "vn"` prints `Việt Nam`, `"mik "` prints `mình`, and `"xin "` is unchanged

## Must never break

- A word that is not a listed shortcut is never replaced at word end (auto-restore and Vietnamese typing keep their decisions).
- Escape still restores the raw keys of the current word.
- The ending key is never swallowed when nothing is replaced.
- The key-decision path stays under 1 ms; Secure Input still passes every key untouched and drops the word.

## Failure modes

- A shortcut collides with an English word or a Vietnamese word the user types → the corpus pins the list, which avoids both; a future entry is a one-line list change with a row.
- An unlisted word is expanded by a bug → the corpus test's `unlisted_words_stay` covers the list's non-matches (`vieejt`, `xin`, `abc`).
- A shortcut containing a Telex transform key renders differently from its keys → the expansion still replaces the shown rendering (backspaces cover it); the list avoids such keys.
- The expansion contains spaces or diacritics → it is injected as one UTF-8 string; the FFI test and the CLI test cover it.

## Out of scope

- The user-editable JSON file in `~/Library/Application Support/` (needs shell persistence and a settings surface).
- Case variants, multi-word shortcuts, and a settings toggle.
- Expanding on punctuation or arrow keys (only Space and Enter end a word today).

## Review
