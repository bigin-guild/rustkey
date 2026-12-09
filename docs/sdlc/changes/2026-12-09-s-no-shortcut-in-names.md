# No shortcut inside a domain, path or email address

## Why

**Request (verbatim):** "khi nhập .vn trên thanh địa chỉ của chrome nếu có viết tắt vn thì sẽ bị chuyển thành từ đầy đủ, nhưng đang gõ domain thì hành vi đó là không hợp lý"

**Proof:** typing `google.vn` then Return (or Space) gives `google.Việt Nam`; `ac_001_no_shortcut_after_a_domain_path_or_email_character` failed with `Some("Việt Nam")`.

**Root cause:** `.` is a punctuation key (`keycode::Input::EndsWord`): it ends the word `google`, so `vn` starts a new word, and `finish_word` expands it against the shortcut list as if it stood on its own.

PRD: [§ 5.2 abbreviations.rs](../prd.md#52-các-module-chính) (gõ tắt).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A word typed straight after `.`, `@`, `/`, `\`, `:`, `-` or `_` (no space between) never expands a shortcut; English restore and learned words still apply | only after `.`; only in browsers' address bars | these characters join the parts of a domain, URL, path or email address in every app; the app or field type isn't known to the engine |
| `(`, quotes, `,`, `;` and other punctuation still let a shortcut expand | every punctuation key | `(vn)` and `“vn”` are written as words; `,vn` is a missing space |
| The character comes from the layout when the shell sends it, else the US key, as the sentence-mark check does | keycodes only | AZERTY and Dvorak put these characters on other keys |
| Deleting the joining character before the word (Backspace with no word) lets the shortcut expand again | keep it suppressed | what precedes the caret is unknown then, the same rule the sentence capital uses |

## Acceptance criteria

- **AC-001** `google.vn` + Return or Space stays `google.vn`; `vn` right after `.`, keypad `.`, `/`, `\`, `-`, `_`, `:` or `@` doesn't expand.
- **AC-002** On a non-US layout the printed character decides: `vn` after AZERTY's `.` stays, after its `;` expands.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/ffi/tests/abbreviations.rs › ac_001_no_shortcut_after_a_domain_path_or_email_character | `cd rust/ffi && cargo test --test abbreviations ac_001_no_shortcut_after_a_domain_path_or_email_character` |
| AC-002 | rust/ffi/tests/layouts.rs › a_shortcut_after_a_layout_period_does_not_expand | `cd rust/ffi && cargo test --test layouts a_shortcut_after_a_layout_period_does_not_expand` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README § Abbreviations, CHANGELOG (Unreleased); no privacy claim changes
- [x] The change's record links the PRD section it implements — prd.md § 5.2, linked in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the user tried the built app: `google.vn` + Return in Chrome's address bar stays, `vn` + Space in TextEdit gives `Việt Nam`, 2026-12-09

## Must never break

- Shortcuts typed as words expand as before: the first word, after a space, after `. `, after `(`, after `,`, and after a deleted `.` (`rust/ffi/tests/abbreviations.rs › a_shortcut_on_its_own_still_expands`).
- Punctuation and digits still end the word and restore English keys as before.
- No allocation added on a letter key.

## Out of scope

- Telling address bars apart from other fields: the engine doesn't know the field.
- A shortcut typed right before `.` (`vn.com`): the `.` ends `vn` and it expands; a separate change if wanted.

## Review

No review ran: no trigger fired.
