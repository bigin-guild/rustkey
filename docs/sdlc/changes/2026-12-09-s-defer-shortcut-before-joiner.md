# A shortcut before a joining character waits for the next key

## Why

**Request (verbatim):** "ok, làm phần hoãn bung qua ký tự nối đi". It follows "vậy trường hợp gõ vn đầu tiên trong ô địa chỉ thì xử lý thế nào?", the case [2026-12-09-s-no-shortcut-in-names](2026-12-09-s-no-shortcut-in-names.md) left out of scope.

**Proof:** typing `vn.com` then Return gives `Việt Nam.com`. `a_shortcut_before_a_joining_character_waits_for_the_next_key` failed with `"Việt Nam.com\n"`.

**Root cause:** `.` ends the word (`keycode::Input::EndsWord`), so `finish_word` expands `vn` at once, before the next key can tell whether `vn` is a word ending a sentence (`vn. `) or the first part of a name (`vn.com`).

PRD: [§ 5.2 abbreviations.rs](../prd.md#52-các-module-chính) (gõ tắt).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A shortcut ended by `.`, `@`, `/`, `\`, `:`, `-` or `_` stays as typed; the next key decides: Space or Return replaces it and the joining character with the expansion and the character (`vn.` → `Việt Nam.`), any other key leaves it | expand on the joining character as before; never expand before a joining character | `vn.com` is a name, `vn.` + Space is a sentence; only the next key tells them apart |
| Only Space and Return expand the waiting shortcut | every key that isn't a letter or digit | `vn.,` or `vn./` don't end a sentence; a closing bracket or quote after `vn.` is rare and loses the expansion |
| Anything that ends a word in the engine (a reset from a click or caret jump, a setting change, a modifier chord) drops the waiting shortcut | keep it until the next key | the text before the caret is unknown after it |
| The sentence capital applies as it would have at the joining character | recompute at Space | the word's capital is decided when it started |
| `vn` + Return alone in an address bar still expands | detect the field | the engine doesn't know the field; Escape before Return gives back `vn` |

## Acceptance criteria

- **AC-001** `vn.com` + Return stays `vn.com`; `vn.` shows `vn.` (nothing changes at the joining character); `vn/b` and `vn@gmail.com` stay as typed.
- **AC-002** After a reset (caret moved) a waiting shortcut is dropped: `vn.`, reset, Space passes through untouched.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/ffi/tests/abbreviations.rs › a_shortcut_before_a_joining_character_waits_for_the_next_key | `cd rust/ffi && cargo test --test abbreviations a_shortcut_before_a_joining_character_waits_for_the_next_key` |
| AC-002 | rust/ffi/tests/abbreviations.rs › a_reset_drops_the_waiting_shortcut | `cd rust/ffi && cargo test --test abbreviations a_reset_drops_the_waiting_shortcut` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README § Abbreviations, CHANGELOG (Unreleased); no privacy claim changes
- [x] The change's record links the PRD section it implements — prd.md § 5.2, linked in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the user tried the built app: `vn.com` + Return in Chrome stays, `vn.` + Space and `vn` + Space in TextEdit expand, 2026-12-09

## Must never break

- A shortcut ending a sentence still expands: `vn. ` → `Việt Nam. `, `bc vn.` + Return → `bc Việt Nam.`, `vn/ ` → `Việt Nam/ ` (`rust/ffi/tests/abbreviations.rs › a_shortcut_ending_a_sentence_expands_on_space_or_return`).
- Shortcuts ended by Space, Return or other punctuation (`,`, `;`, `)`) expand at once, as before.
- `google.vn` stays `google.vn` (the previous change).
- No allocation added on a letter key.

## Out of scope

- `vn` + Return alone in an address bar: it still expands (see Decisions).

## Review

No review ran: no trigger fired.
