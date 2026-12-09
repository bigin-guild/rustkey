# `=`, `&`, `?` and `#` join a name too

## Why

**Request (verbatim):** "thêm đi", answering the offer to add `=`, `&`, `?` and `#` to the joining characters of [2026-12-09-s-no-shortcut-in-names](2026-12-09-s-no-shortcut-in-names.md) and [2026-12-09-s-defer-shortcut-before-joiner](2026-12-09-s-defer-shortcut-before-joiner.md), after "Còn mấy từ khác thì sao?".

**Proof:** typing `?lang=vn&lang=ko ` gives `?lang=Việt Nam&lang=không `. `a_shortcut_in_a_query_string_or_hashtag_stays` failed with that text.

**Root cause:** `keycode::joining_char` knows only `.`, `@`, `/`, `\`, `:`, `-` and `_`, so a shortcut after `=` or `#` expands as a word, and one before `&` or `?` expands at once instead of waiting.

PRD: [§ 5.2 abbreviations.rs](../prd.md#52-các-module-chính) (gõ tắt).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `=`, `&`, `?` and `#` join a name, with the same two rules: a shortcut right after one stays, a shortcut before one waits for Space or Return | `?` and `#` left out because they appear in prose | they carry URL query strings and fragments; `ko?` + Space still gives `không?` because the shortcut only waits, and `#vn` staying is right for a hashtag |
| US keys: `=` (and the keypad's), `&` on Shift+7, `?` on Shift+/, `#` on Shift+3; other layouts by the printed character | keycodes only | same as the existing joining characters |

## Acceptance criteria

- **AC-001** `?lang=vn&lang=ko ` stays as typed, `vn?lang=ko#vn` + Return stays, and `#vn ` stays.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/ffi/tests/abbreviations.rs › a_shortcut_in_a_query_string_or_hashtag_stays | `cd rust/ffi && cargo test --test abbreviations a_shortcut_in_a_query_string_or_hashtag_stays` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README § Abbreviations, CHANGELOG (Unreleased); no privacy claim changes
- [x] The change's record links the PRD section it implements — prd.md § 5.2, linked in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: not tried by hand; the user asked to ship and release straight away, and the tests drive `vietkey_process_key` as the shell does, with the same waiting and joined rules the user tried on the two previous changes

## Must never break

- A question ending in a shortcut expands on Space: `ko? ` → `không? ` (`rust/ffi/tests/abbreviations.rs › a_shortcut_ending_a_sentence_expands_on_space_or_return`).
- `?` and `!` still mark a sentence end for the sentence capital.
- The earlier joining characters behave as before.

## Out of scope

- `!`, `+`, `%` and `~`: rare in names Vietnamese users type, common in prose.

## Review

No review ran: no trigger fired.
