# A third vowel that undoes a circumflex no longer comes back at word end

## Why

**Request (verbatim):** "nếu gõ 2 chữ e thì chuyển thành ê, gõ thêm 1 chữ e nữa thì thành 2 chữ ee nhưng sau khi kết thúc sẽ thành eee". Typing `beeep` shows `beep` while typing, then Space turns it into `beeep`.

**Root cause:** `Buffer`'s word-end restore for a word that isn't Vietnamese rebuilds the typed keys and drops an undo key only in the middle of a run of three (`passs` → `pass`): a tone key undoes as the second of its run. A vowel undoes its circumflex as the third (`e e` → ê, `e` → `ee`), so the undo key stayed and the restore gave all three.

PRD: [§ 6 Auto-restore tiếng Anh](../prd.md#6-auto-restore-tiếng-anh).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Drop an `a`, `e` or `o` undo key that ends a run of three only when that spelling is a dictionary English word and the typed keys are not | always drop it | on Gõ Nhanh's 100k English list it turned `aaa`, `eee`, `ddd`, `oooh` and 3 more into two letters |
| Only `a`, `e`, `o` | any letter | `dddi` (KEEP in `stroke_cases.tsv`) became `ddi`, which the dictionary lists |

## Acceptance criteria

- **AC-001** `beeep`, `Beeep`, `seeen`, `freee`, `goood`, `feeelings` end as `beep`, `Beep`, `seen`, `free`, `good`, `feelings`.
- **AC-002** A run of three with no English word behind it keeps the keys typed: `aaa`, `eee`, `baaack`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001, AC-002 | rust/engine/tests/undo_english_corpus.rs › a_third_vowel_undoing_the_circumflex_ends_as_the_english_word | `cargo test` in `rust/engine` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased); knowledge/gotchas/telex-undo-vs-double-letters.md (the vowel's undo is the last of three); no privacy claim changes
- [x] The change's record links the PRD section it implements — prd.md § 6, linked in Why
- [x] A user-visible change tried by hand through the CLI — `rustkey type "beeep seeen freee goood aaa eee baaack vieejt passs dddi booongs "` prints `beep seen free good aaa eee baaack việt pass dddi boóng`; on Gõ Nhanh's lists, 96,132 of 97,592 English words end as typed and 30,327 of 30,337 Telex pairs are right, the same words before and after the change

## Must never break

- English words with a doubled tone key still end as typed (`KEEP` rows; Gõ Nhanh's English list unchanged word for word).
- Vietnamese words type as before (Gõ Nhanh's Telex pairs unchanged; `xooong` → `xoong`, `booong` → `boong`).
- `dddi` stays `dddi`.
- A letter key allocates nothing (`engine_allocs`).

## Performance

The rule runs once at the end of a word that isn't Vietnamese, never per key. `make bench`, three alternating runs each on an Apple M4 with other work running: Rustkey 76–168 ns per key p50 with the change, 86–161 ns without; the runs overlap, far under the 1 ms budget.

## Review

No review ran: no trigger fired.
