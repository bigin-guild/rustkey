# `uy` takes a `t` or `p` final: buýt, suýt, xuýt, tuýp

## Why

**Request (verbatim):** "yes, fix uyt", after the Gõ Nhanh corpus run found that `buýt`, `huýt`, `suýt`, `xuýt` and `nguýt` come back as the typed keys.

**Proof:** typing `buyts` and ending the word gives `buyts`, not `buýt` (likewise `huyts`, `suytj`, `xuyts`, `nguyts`, `tuyps`). These are 16 of the 19 Vietnamese Telex pair failures in Gõ Nhanh's corpus that aren't a late `đ`.

**Root cause:** `takes_no_final` (`rust/engine/src/auto_restore.rs`) treats a multi-vowel rhyme ending in a glide as open, with only `uynh` and `uych` as exceptions. `uyt` (buýt, huýt, suýt, xuýt) and the loanword `uyp` (tuýp) are real rhymes too, so `is_valid_syllable` rejects them and the word-end restore returns the raw keys (prd.md §6.1, layer 3: a rendering that is not a valid syllable is restored).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Add `t` and `p` to the finals `uy` accepts, beside `nh` and `ch` | Accepting any final after `uy` | `uyn`, `uym`, `uyc`, `uyng` aren't Vietnamese rhymes; keeping them invalid keeps English words like those restoring |

## Acceptance criteria

- **AC-001** prd.md §6.1: Given a word whose rhyme is `uy` + `t` or `p` with sắc or nặng, when the word ends, then the Vietnamese rendering stays: `buyts` → `buýt`, `huyts` → `huýt`, `suyts` → `suýt`, `suytj` → `suỵt`, `suyjt` → `suỵt`, `xuyts` → `xuýt`, `nguyts` → `nguýt`, `tuyps` → `tuýp`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/auto_restore_corpus.rs` › `ac_001_uy_takes_a_t_or_p_final` | `cargo test --manifest-path rust/engine/Cargo.toml --test auto_restore_corpus ac_001_uy` |

## Must never break

- `uynh` and `uych` stay valid (`huynhf` → `huỳnh`, `huychj` → `huỵch`, the auto-restore corpus).
- A stop final still takes only sắc or nặng: `huytf` ends as typed.
- English words keep their letters at word end: the English common-words and GõViệt corpora still pass.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — n/a: a bug fix; the README's valid-syllable rule already promises these words stay Vietnamese
- [x] The change's record links the PRD section it implements — AC-001 cites prd.md §6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "buyts huyts suytj xuyts nguyts tuyps huynhf huytf"` prints `buýt huýt suỵt xuýt nguýt tuýp huỳnh huytf`. On Gõ Nhanh's lists, Vietnamese Telex pair failures with `uy` went from 16 to 0, and no English word of the 100k newly fails

## Out of scope

- `đ` typed after other letters (`dadjm` → `đạm`), the other 99% of the corpus failures.

## Review

No review ran: no trigger fired.
