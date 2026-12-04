# A Telex undo ends as the English word it spells: worrk → work

## Why

**Request (verbatim):** "worrk, homo musst be hôm, double rr and ss should be fix". Asked how to tell `worrk` from `error`, the user chose "English word list".

**Proof:** `rustkey type "worrk carr jusst"` prints `worrk carr jusst`. The user typed `rr` to undo the hỏi tone and expects `work` (prd.md §6.1).

**Root cause:** since `2026-12-04-m-english-double-letters`, a restored word keeps every typed key, because an undo (`worrk`) and a real double letter (`error`) are the same keys. That change ruled out a word list as more than the fix needed. The user now asks for one.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| When a restored word holds Telex undo keys, it ends without them only if that spelling is one of the 10,000 most common English words and the spelling as typed is not: `worrk` → `work`, while `error`, `pass`, `passport` and `classroom` stay | Dropping undo keys before a consonant | The user chose the word list; the consonant rule breaks `passport`, `classroom` and `offline` |
| The list is Gõ Nhanh's `english_100k.txt`, first 10,000 lines, letters only (9,917 words), in `rust/engine/data/english_common_10k.txt` | The 183-word auto-restore list | That list holds only words whose rendering goes wrong; `pass` and `car` aren't on it. BSD 3-Clause, already credited in ATTRIBUTION.md |
| Only an undo key typed right after the same key counts (`worrk`, `jusst`), and only tone keys | Every undo key, `aa`/`ww`/`dd` escapes too | With any undo key, 415 English plurals broke (`absences` → `absence`: the final `s` undid an earlier `s` tone); the user asked about doubled `rr` and `ss` |
| It is searched only at word end, and only when the word has an undo key | A set built at start-up | Only a rare path pays: a linear scan of 9,917 words. Measured by AC-002's timed test |
| `double_letters.tsv`'s `carr` and `dirrt` now end as `car` and `dirt`, and `carr` leaves `known_limitations.tsv`; `cerrt` stays (`cert` is not in the top 10,000) | Keeping those rows | They pinned the behaviour this change reverses for common words |

## Acceptance criteria

- **AC-001** prd.md §6.1: Given an English word typed with a Telex undo (a tone key twice), when the word ends, then it reads as the word without the undo key when only that spelling is a common English word: `worrk` → `work`, `carr` → `car`, `jusst` → `just`, `starrt` → `start`, `firrst` → `first`, `lasst` → `last`, `mixx` → `mix`, `Worrk` → `Work`.
- **AC-002** prd.md §6.1: Restoring a word with an undo key stays within the latency budget: 100,000 word ends of `worrk` average under 1 ms each.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/undo_english_corpus.rs` › `ac_001_an_undo_ends_as_the_english_word` | `cargo test --manifest-path rust/engine/Cargo.toml --test undo_english_corpus ac_001` |
| AC-002 | `rust/engine/tests/undo_english_corpus.rs` › `ac_002_undo_restore_within_budget` | `cargo test --manifest-path rust/engine/Cargo.toml --test undo_english_corpus ac_002` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's English words section describes the undo rule; ATTRIBUTION.md names the new data file
- [x] The change's record links the PRD section it implements — AC-001 and AC-002 cite prd.md §6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "worrk carr jusst error passport classroom passs aaa hocj tienges"` prints `work car just error passport classroom pass aaa học tiếng`. On Gõ Nhanh's lists: Vietnamese Telex pairs unchanged (5,139 failures before and after, none new); English 100k words not ending as typed 2,315 → 2,393 (the 78 rare words in Out of scope)

## Must never break

- English words with a real double letter end as typed: `error`, `pass`, `passport`, `classroom`, `address`, `mass`, `different`, `necessary`, `success`, `offline` (`undo_english_corpus.rs` › `real_double_letters_are_kept`), and the double-letters, English common-words and GõViệt corpora pass.
- A run of three still collapses to two: `passs` → `pass`.
- Vietnamese words are unchanged: `hocj` → `học`, `vieets` → `viết`.
- Escape returns the exact keys typed.

## Out of scope

- 78 rare English words whose doubled letter is undone (`dessert` → `desert`, `canvass` → `canvas`), none in the top 10,000, listed in `known_limitations.tsv`. A 100k list would block the fix, since names like `carr` and `barr` are on it.
- Uncommon words (`cerrt` → `cerrt`): Escape gives `cert` and learns it.
- Undo keys that aren't tone keys (`ww`, `aaa`, `dd`).

## Review

No review ran: low risk, no trigger fired (no public surface, 2 source files, no UI path); every AC red then green (verify.py). Measured on Gõ Nhanh's lists: no Vietnamese regression; 78 rare English words now lose a doubled letter, listed in known_limitations.tsv. Process note: the first build dropped every undo key and broke 415 English plurals, so the rule was narrowed to an adjacent doubled tone key before shipping.
