# Chat words keep their rendering

## Why

**Request (verbatim):** "thêm những từ viết tắt hoặc thông dụng vào từ điển, ví dụ: đc, ể" — then "cả vni nữa nhé" and "kiểm tra github issue".

GitHub issue [#99](https://github.com/bigin-guild/rustkey/issues/99) "Bug VNI key ở chữ viết tắt": typing `d9c` in VNI always ends as `d9c`; expected `đc`.

**Proof (2026-12-11, `rustkey type`):** Telex `ddc` → `ddc`, `eer` → `eer`; VNI `d9c` → `d9c`, `d9k` → `d9k`, `d9t` → `d9t`.

**Root cause** (`rust/engine/src/buffer.rs`, `Engine::end_word_with`): `đc` has no vowel, so it is no valid syllable and the `!is_valid()` branch gives back the typed keys (both methods). `ể` follows the spelling rules but is missing from `vietnamese_syllables.txt`, and `eer` is in the English dictionary, so the Telex dictionary branch restores `eer` (VNI `e63` already ends as `ể`). Today only a learned word (Learned Words → Keep as) keeps them.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A built-in list of chat words, `rust/engine/data/chat_words.txt`, one rendering a line; a word whose rendering is on it keeps the rendering at word end, in Telex and VNI | adding them to `vietnamese_syllables.txt` | `đc` has no vowel, so it never reaches the syllable check; a list of renderings covers both kinds and both methods |
| Checked after the shortcut expansion, before every restore branch | before the shortcuts | a shortcut is the user's explicit choice; none of today's shortcuts renders a chat word |
| The list: `đc` (được), `đk` (được, điều kiện), `đt` (điện thoại), `đh` (đại học), `đg` (đường), `ể` | a long list; slang and swear forms (`đm`, `vl`) | the request's two examples, issue #99, and the `đ` short forms chat uses most; more can be added a line at a time |
| Matched ignoring case (`Đc`, `ĐC` keep too), without allocating | exact match | Shift at a sentence start is common in chat; the word-end path stays allocation-free (`rust/bench` engine_allocs) |
| A learned word still wins (the shell checks it before the engine) | — | Learned Words is the user's own override |

## Acceptance criteria

- **AC-001** In Telex, `ddc`, `ddk`, `ddt`, `ddh`, `ddg` and `eer` end as `đc`, `đk`, `đt`, `đh`, `đg` and `ể`; `DDc` ends as `Đc`.
- **AC-002** In VNI, `d9c`, `d9k`, `d9t`, `d9h`, `d9g` and `e63` end as `đc`, `đk`, `đt`, `đh`, `đg` and `ể`; `D9c` ends as `Đc` (issue #99).
- **AC-003** Every entry of `chat_words.txt` is lowercase, sorted, unique, and renders from some keys (no blank or ASCII-only line).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/chat_words.rs › ac_001_telex_chat_words_keep_their_rendering | `cargo test --manifest-path rust/engine/Cargo.toml --test chat_words ac_001` |
| AC-002 | rust/engine/tests/chat_words.rs › ac_002_vni_chat_words_keep_their_rendering | `cargo test --manifest-path rust/engine/Cargo.toml --test chat_words ac_002` |
| AC-003 | rust/engine/tests/chat_words.rs › ac_003_the_list_is_clean | `cargo test --manifest-path rust/engine/Cargo.toml --test chat_words ac_003` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (English words), CHANGELOG (Unreleased → Fixed); no new data flow
- [x] The change's record links the PRD section it implements — prd.md § 6 (6.1), linked below
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type 'ddc eer DDc ddk more text'` → `đc ể Đc đk more text`; `rustkey type --vni 'd9c e63 D9c d9t'` → `đc ể Đc đt` (2026-12-11)

PRD: [§ 6 Auto-restore tiếng Anh](../prd.md#6-auto-restore-tiếng-anh) (§ 6.1).

## Must never break

- Other words end as before: `ddm` stays `ddm`, `d9m` stays `d9m`, `err` ends `er`, `more` and `text` come back as typed, the shortcut `dc` still expands to `được` (`chat_words.rs` › other_words_end_as_before, `KEEP` rows).
- A shortcut still expands, and a learned word still wins over the list.
- The word-end path allocates nothing new and stays under 1 ms (`rust/bench` engine_allocs, `rust/ffi/tests/performance.rs`).

## Out of scope

- A user-editable version of this list (Learned Words → Keep as already does that).
- Adding chat words to `vietnamese_syllables.txt`.

## Review

No review ran: low risk, no trigger fired; every AC red then green (verify.py).
