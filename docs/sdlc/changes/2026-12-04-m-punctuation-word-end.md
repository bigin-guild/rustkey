# Punctuation and digits end a word like Space

## Why

**Request (verbatim):** "Learned word + punctuation" — ticket CR-7 from the learned-words review: a learned English word is restored only when Space or Enter ends it; ending it with punctuation (`sees,`) leaves the Vietnamese rendering.

The cause is wider than learned words. A punctuation or digit key is not in the keycode table, so the C ABI drops the word without running any word-end step: English auto-restore (`cert,` stays `cẻt,`), learned words (`sees,` stays `sế,`) and abbreviations (`vn.` stays `vn.`) all miss. prd.md §5.2 says abbreviations expand "on Space or a word-ending character", and §6.1's restore is meant to run whenever a word ends.

**The user's words:** chosen from the open tickets while the signing certificate is pending.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Every main-keyboard key that types a digit or punctuation (`1`–`0`, `- = [ ] \ ; ' , . / \``, shifted or not) ends the word with the same step as Space: learned word, then abbreviation or English restore, then the key passes through | Only `, . ; : ! ?` | A word ends at any character that can't be part of it; `cert)`, `text2` and `"vn"` are as common as `cert,` |
| Arrows, Tab, Delete and every other key still end the word without replacing anything | Restoring on any key | Those keys move the caret or focus: a replacement there would edit text the user has moved away from |
| The step lives in the C ABI next to Space's, with the keycode list in `keycode.rs` | A new engine `Key` variant | The engine already exposes `end_word`; which physical keys end a word is a keyboard-layout fact, and that table is the FFI's |

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** prd.md §6.1: Given an English word (`text`, on the list) or an invalid rendering (`cert`), when the user types `,`, `.`, `?` (Shift+`/`), `!` (Shift+`1`) or a digit after it, then the field reads the typed word followed by that character (`text,`, `cert.`, `cert?`, `cert!`, `cert2`).
- **AC-002** prd.md §6.1 mechanism 2: Given a learned word (`sees`), when the user types `,` after it, then the field reads `sees,`.
- **AC-003** prd.md §5.2: Given an abbreviation (`vn`), when the user types `.` after it, then the field reads `Việt Nam.`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/ffi/tests/punctuation.rs` › `ac_001_punctuation_restores_english` | `cargo test --manifest-path rust/ffi/Cargo.toml --test punctuation ac_001` |
| AC-002 | `rust/ffi/tests/punctuation.rs` › `ac_002_learned_word_restores_on_punctuation` | `cargo test --manifest-path rust/ffi/Cargo.toml --test punctuation ac_002` |
| AC-003 | `rust/ffi/tests/punctuation.rs` › `ac_003_abbreviation_expands_on_punctuation` | `cargo test --manifest-path rust/ffi/Cargo.toml --test punctuation ac_003` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's English words section names digits and punctuation as word ends and arrows as non-replacing
- [x] The change's record links the PRD section it implements — AC-001 cites prd.md §6.1, AC-002 §6.1 mechanism 2, AC-003 §5.2
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: the TextEdit check is owed (the user chose to try it later), and the engine CLI has no punctuation key, so the C ABI field model in `rust/ffi/tests/punctuation.rs` stands in; `Rustkey.app` is rebuilt and the user chose to try it in TextEdit later (owed: `cert,` → `cert,`, `vn.` → `Việt Nam.`, `vieejt,` → `việt,`)

## Must never break

- A Vietnamese word followed by punctuation keeps its rendering (`việt,`), and the punctuation itself always reaches the app.
- Arrows and other non-typing keys end the word without replacing text (the existing `ac_006_bypass_keys_clear_the_word` test).
- Control, Option and Command chords and Secure Input still pass every key through untouched.

## Out of scope

- Keypad digits and operators, and non-US layouts (the keycode table is US-only).
- Learning a word from punctuation; learning still needs Escape.

## Review

No review ran: low risk, no trigger fired (no public surface, 2 source files, no UI path); every AC red then green (verify.py). The existing ac_006_bypass_keys_clear_the_word test still proves arrows end the word without a replacement. The TextEdit hand check is owed: the user chose to try it later.
