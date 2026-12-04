# A changed tone deleted with its vowel leaves no stray key

## Why

**Request (verbatim):** "fix all items, except 7 as accepted" — item 1 of the production-readiness audit: a tone change then Backspace leaves a stray raw key (t a s f BS Space → "ts"; the superseded tone key stays in raw, telex.rs:92-100; Escape returns it too).

Changing a tone (`s` then `f`) and then deleting the vowel is ordinary typing. Today the next Space types an extra letter the user never sees on screen: `tasf`, Backspace, Space turns `t` into `ts`.

**Bug:** `tasf`, Backspace, Space → the FFI replaces the visible `t` with `ts` (reproduced through `vietkey_process_key` in the audit). Root cause: `Word::press_tone` keeps one `tone_key`; a different tone key overwrites it, so the earlier tone key's raw index belongs to no letter, no tone and no cancel. When Backspace removes the toned vowel it removes only the latest tone key, and the earlier one stays in `raw`, where `end_word` and Escape read it.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Keep every key that set the current tone (`tone_keys`), and remove them all with the tone | Dropping the superseded key from `raw` when the tone changes | Escape before the Backspace must still return every typed key (`tasf`), as the constitution's ESC rule requires |

## Acceptance criteria

- **AC-001** Given `tasf` (shown `tà`) or `hoasjf` in the new tone style (shown `hoà`), when Backspace deletes the toned vowel and the word ends, then the word stays as shown (`t`, `ho`) with no stray letter.
- **AC-002** Given `tasf` and a Backspace, when Escape is pressed, then it returns `t`, the keys still on screen.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/tone_change_backspace.rs › a_changed_tone_deleted_with_its_vowel_leaves_no_stray_key_at_space | `cd rust/engine && cargo test --test tone_change_backspace a_changed_tone_deleted_with_its_vowel_leaves_no_stray_key_at_space` |
| AC-002 | rust/engine/tests/tone_change_backspace.rs › escape_after_deleting_a_changed_tone_returns_only_the_keys_left | `cd rust/engine && cargo test --test tone_change_backspace escape_after_deleting_a_changed_tone_returns_only_the_keys_left` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — n/a: README's Editing section already says Backspace removes one visible letter with its tone; this makes the code match
- [x] The change's record links the PRD section it implements — [prd.md §5 Engine Rust](../prd.md#5-engine-rust--thiết-kế-chi-tiết) (buffer, ESC rollback)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — replayed t a s f Backspace Space through `vietkey_process_key`: Space now passes through (before: replaced `t` with `ts`)

## Must never break

- Escape before any Backspace returns every typed key (`tasf` → `tasf`; `assts` after Backspace → `asss`).
- A tone typed twice still cancels (`tass` → `tas`).

## Out of scope

- Keys orphaned by a tone cancel (`tass`) stay in raw as today, so Escape returns them.

## Review

No review ran: no trigger fired.
