# English double letters end as typed

## Why

**Request (verbatim):** "go ahead" — after this proposal: fix the regression from `49664d8`, where the word-end restore drops a repeated tone key, and add the GõViệt and Gõ Nhanh English rows as a regression test.

Since `49664d8` the word-end restore (prd.md §6.1) drops every key that undid a Telex tone, so English words with a tone key typed twice lose a letter: `different` → `diferent`, `results` → `result`, `loss` → `los`, `address` → `addres`. On Gõ Nhanh's `english_100k.txt` list, 97,798 words came out as typed at `5556490` and 86,498 now; 11,456 lose a letter, 1,031 of them among the 10,000 most frequent.

**Root cause:** `Buffer::end_word` (`rust/engine/src/buffer.rs`) filters out `Word::cancel_keys()` when it restores an invalid syllable. A real English double letter (`mass`, `different`) and a deliberate Telex undo (`carr` meaning `car`) are the same key sequence, so the key order alone can't tell them apart.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A restored word keeps every typed key; only a cancel key followed by the same key is dropped, so a run of three collapses to two (`passs` → `pass`) | Dropping every cancel key (`49664d8`); a 10k English word list to recognise the intended word after an undo | The user chose it: it fixes all 11k words with the smallest change and follows constitution VI (leave what the user typed intact when unsure). Plain `cert` and `dirt` already restore through the stop-final rule; `car` (shown `cả`) is fixed with Escape, which also learns it |
| `word_end_cases.tsv`'s AC-002 rows and `ac_002_undo_keys_are_dropped` are removed | Editing them in place | They pin the behaviour this change reverses; `double_letters.tsv` holds the same words with the new expectations |
| Reference rows are copied with a notice in each file and the full licences in `ATTRIBUTION.md` | Linking to the repos only | MIT and BSD 3-Clause require the copyright notice and licence text to travel with copies |

## Acceptance criteria

- **AC-001** prd.md §6.1: Given an English word with a tone key (s, f, r, x, j) typed twice, adjacent or not (`different`, `results`, `address`, `loss`, `mass`, `necessary`, `current`), or a Telex undo the user typed (`carr`, `cerrt`, `certr`, `dirrt`), when the word ends and is restored, then it comes back exactly as typed.
- **AC-002** prd.md §6.1: Given a run of three identical tone keys (`passs`, `errror`, `affford`, `isssue`, `mirrror`), when the word is restored, then the run comes back as two (`pass`, `error`, `afford`, `issue`, `mirror`).
- **AC-004** prd.md §6.1: Each of the 1,031 common English words (Gõ Nhanh's top 10,000) that lost a letter at `49664d8` ends exactly as typed.
- **AC-005** prd.md §6.1: Each row of GõViệt's `english_restore.tsv` ends as that file expects.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/double_letters_corpus.rs` › `ac_001_doubled_tone_keys_end_as_typed` | `cargo test --manifest-path rust/engine/Cargo.toml --test double_letters_corpus ac_001` |
| AC-002 | `rust/engine/tests/double_letters_corpus.rs` › `ac_002_a_run_of_three_collapses_to_two` | `cargo test --manifest-path rust/engine/Cargo.toml --test double_letters_corpus ac_002` |
| AC-004 | `rust/engine/tests/double_letters_corpus.rs` › `ac_004_common_english_words_end_as_typed` | `cargo test --manifest-path rust/engine/Cargo.toml --test double_letters_corpus ac_004` |
| AC-005 | `rust/engine/tests/double_letters_corpus.rs` › `ac_005_goviet_english_restore_rows` | `cargo test --manifest-path rust/engine/Cargo.toml --test double_letters_corpus ac_005` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's English words section now says doubled letters and undo keys come back as typed and a run of three ends as two; ATTRIBUTION.md holds the copied rows' licences
- [x] The change's record links the PRD section it implements — every AC cites prd.md §6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "different results address mass carr passs cert hocj vieejt"` prints `different results address mass carr pass cert học việt`; on Gõ Nhanh's lists 97,979 of 100k English words end as typed (97,798 at 5556490, 86,498 at 49664d8) and the 22k Vietnamese words are unchanged (22,259 pass)

## Must never break

- Vietnamese words keep their rendering at word end; only invalid syllables and English-list words are restored (constitution VI). The stop-final rule still restores `cert` and `dirt`; `class` ends as typed; `hocj` → `học`, `vieets` → `viết` (`double_letters_corpus.rs` › `stop_final_rule_and_vietnamese_unchanged`, the `keep` rows).
- Escape still returns the exact raw keys, every key included.
- Typing while the word is open is unchanged (`carr` shows `car` until the word ends).

## Out of scope

- English words that render a valid Vietnamese word (`of` → `ò`, `this` → `thí`): the deliberate trade-off of `english-list-collisions.md`.
- Gõ Nhanh's typing-order permutations and the other gaps found in the comparison (`uyt` tones, `oong`, a lone `w`, Backspace mid-word): separate changes.
- `carr` and `cerrt` as an undo meaning `car` and `cert`: listed in `known_limitations.tsv`.

## Review

No review ran: low risk, no trigger fired (no public surface, 1 source file, no UI path); every AC red then green (verify.py). Lessons filed: [Telex undo vs double letters](../../../knowledge/gotchas/telex-undo-vs-double-letters.md). The engine latency test (performance.rs) passes in the full suite.
