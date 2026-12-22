# A third press of a doubled key gives the plain letters

## Why

**Request (verbatim):** ok, trong trường hợp người dùng telex cần thì gõ ký tự thêm 1 lần nữa

Since [capital abbreviations keep their Đ](2026-12-22-s-caps-abbreviations.md), `DDL` ends as `ĐL`, so a Telex
user who means the letters `DDL` (the SQL term, `DDR`, `HDD`) needs a way to type them. The Telex way is to
press the key once more: `DDDL` shows `DDL` while typing, but the word end gave `DDDL` back. This makes the
word end keep what the screen shows (prd.md § 6).

**The user's words:** While it was being built: "áp dụng cho mọi trường hợp, gõ ký tự bị chuyển đổi thêm 1 lần nữa sẽ trả về ký tự trước khi chuyển đổi" — so the rule covers every word, not only abbreviations in capitals.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| In Telex, the third of three `a`, `e`, `o` or `d` in a row (the press that undoes the circumflex or the stroke) is always dropped at the word end, in any word and any case. | Only capitals with no vowel (the first plan); only when the shorter spelling is an English word (the rule until now) | The user's second message asks for every case. It reverses the earlier call recorded in `knowledge/gotchas/telex-undo-vs-double-letters.md`, where `aaa`, `eee`, `oooh` and `dddi` kept all three keys. |
| Tone keys and `w` keep their rules | Changing `mass`, `error`, `aww` | There the second press is the undo and already ends as the screen shows (`ass` → `as`, `arr` → `ar`), except where the typed keys are an English word with a real double letter (`mass`, `error`). Dropping those cost thousands of English words a letter (the same gotcha). |
| A word on the 10,000 common English words that is spelt with three in a row keeps them (`ieee`) | Dropping the key there too | It is the word, not an undo; the common-words corpus pins it (`double_letters_corpus.rs` › `ac_004_common_english_words_end_as_typed`). |
| Four or more in a row end as before (`DDDDL` → `DĐL`) | — | The fourth press marks again, so the third is no longer the last word on it. |
| VNI is untouched | — | A doubled digit already ends as the letter and one digit (`d99l` → `d9l`). |

**Bug:** `cargo run --manifest-path rust/engine/Cargo.toml -- type DDDL` prints `DDDL` (and `type aaa` prints `aaa`), though the screen showed `DDL` and `aa` while typing. Root cause: `Engine::end_word_with` (`rust/engine/src/buffer.rs`) dropped the third key only when the spelling without it was a dictionary English word and the typed keys were not, and never for `d`.

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** Telex: given `a`, `e`, `o` or `d` typed three times in a row, when the word ends, then it ends with two plain letters there, as the screen showed (`DDDL` → `DDL`, `DDD` → `DD`, `dddl` → `ddl`, `Dddl` → `Ddl`, `addd` → `add`, `aaa` → `aa`, `eee` → `ee`, `ooo` → `oo`), and a `DD` elsewhere in a capital abbreviation is still `Đ` (`DDDLDD` → `DDLĐ`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/caps_abbreviations.rs › a_third_d_gives_the_plain_letters | `cargo test --manifest-path rust/engine/Cargo.toml --test caps_abbreviations a_third_d_gives_the_plain_letters` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md (word-end paragraph), CHANGELOG.md and knowledge/gotchas/telex-undo-vs-double-letters.md; no privacy claim changes
- [x] The change's record links the PRD section it implements — prd.md § 6, in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type DDDL` → `DDL`, `dddl` → `ddl`, `aaa` → `aa`, `ooo` → `oo`, `addd` → `add`, `DDDLDD` → `DDLĐ`; `DDL` → `ĐL`, `beeep` → `beep`, `mass`, `error`, `address`, `ieee` and `DDDDL` → `DĐL` unchanged

## Must never break

- `DDL` → `ĐL` and the other abbreviation rows (`ac_001`, `ac_002` in the same test file).
- English words typed with a third key still lose it (`beeep` → `beep`, `feeelings` → `feelings`, `tooolbarr` → `toolbar`: `undo_english.tsv`), and real double letters come back as typed (`mass`, `address`, `error`: `double_letters.tsv`).
- Four in a row end as before (`DDDDL` → `DĐL`).
- Escape still returns every typed key.

## Out of scope

- Tone keys and `w`, whose second press is the undo (above).
- VNI.

## Review

No review ran: no trigger fired.
