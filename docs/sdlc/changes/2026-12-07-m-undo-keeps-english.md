# A key pressed again to get its letter back keeps the rest of the word as typed

## Why

**Request (verbatim):** "sminisforum when i type minisforum with two ss, one s move to start, same with r j too, some times happended", then, in Teams, typing `minissforum`: "i want when i type a char two times to make it appear again, treat this word as english until backspace press".

Today an undo (`ss` gives back `s`) cancels only that one transform: the next tone key sets a tone again, so `minissforum` shows `minisoủm` and ends that way. After an undo, the user is typing English, and the rest of the word should come out as typed. prd.md § 6 (English auto-restore).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Only a tone key pressed again (Telex `s f r x j`, VNI `1`–`5`) locks the word: every later key is a plain letter | Locking after every undo (`ooo`, `ddd`, `ww`, a Quick Telex pair's third key) | The user's examples are tone keys. Locking after every undo broke 7 of Gõ Nhanh's Vietnamese pairs: loanwords type `ooo` for a plain oo before a tone (`booongs` → boóng, `sooocs` → soóc) |
| A word that doubles several tone keys (`befforr`) keeps the later pairs as typed (`beforr`, was `befor`) | Treating a later pair as another undo | After the first undo the word is English, as asked; the word-end choice still restores dictionary words |
| Backspace lifts the lock, and the next keys transform again; the word's end lifts it too | Lifting it only when Backspace deletes the undo key | The user's words: "until backspace press" |
| The word-end choice is unchanged | Always keeping the screen text | An undo and an English double letter are the same keys (`knowledge/gotchas/telex-undo-vs-double-letters.md`): `different` still ends as typed |
| The stray `s` at the start in Teams is a separate question | Changing Teams' injection now | The engine's replies for the word are right; the stray letter needs reproducing in Teams first |

## Acceptance criteria

- **AC-001** Given Telex, when a tone key undoes its tone (`minissf`, `barrfor`, `majjsx`), then every later key in the word shows as its letter, and `minissforum` ends as `minisforum`.
- **AC-002** Given VNI, when a digit undoes its mark (`a11`), then later digits stay digits: `a115` shows and ends as `a15`.
- **AC-003** Given a locked word, when Backspace is pressed, then the next keys transform again (`minissf`, Backspace, `f` shows `minìs`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/undo_locks_word.rs › keys_after_an_undo_stay_letters | `cargo test --manifest-path rust/engine/Cargo.toml --test undo_locks_word -- keys_after_an_undo_stay_letters` |
| AC-002 | rust/engine/tests/undo_locks_word.rs › vni_keys_after_an_undo_stay_letters | `cargo test --manifest-path rust/engine/Cargo.toml --test undo_locks_word -- vni_keys_after_an_undo_stay_letters` |
| AC-003 | rust/engine/tests/undo_locks_word.rs › backspace_lifts_the_lock | `cargo test --manifest-path rust/engine/Cargo.toml --test undo_locks_word -- backspace_lifts_the_lock` |

## Must never break

- English words with a doubled tone key still end as typed (`different`, `mass`, `successful`; `ac_004_common_english_words_end_as_typed` in `rust/engine/tests/double_letters_corpus.rs`, and Gõ Nhanh's 100k English list no worse than 96,118 of 97,592).
- Vietnamese words type as before (Gõ Nhanh's Telex pairs no worse than 30,326 of 30,336; the corpus tests; `ooo` before a tone, `other_undos_keep_transforming`).
- A letter key allocates nothing (`engine_allocs`).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased), knowledge/gotchas/telex-undo-vs-double-letters.md (the lock and why only tone keys lock), todo (the Teams stray letter, ticketed)
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 6
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "minissforum barrfor majjsx different mass successful booongs vieejt hocj"` prints `minisforum barfor majsx different mass successful boóng việt học`; on Gõ Nhanh's lists, 96,118 of 97,592 English words end as typed and 30,326 of 30,336 Telex pairs are right, the same words as at f71fd2e

## Review

**What fired:** nothing. No path in `areas.ui` changed, `## Public Surface` is none, the diff is three engine source files, and risk is low, so no review ran. Every AC was red, then green (verify.py).

**Deviations:**
- Only tone-key undos lock the word. The first build locked after every undo, which broke 7 Vietnamese loanwords (`boóng`, `soóc`…).
- Two existing tests now expect the lock: `assts` shows `asts`, and `befforr` shows `beforr`.

**Lessons filed:** [knowledge/gotchas/telex-undo-vs-double-letters.md](../../../knowledge/gotchas/telex-undo-vs-double-letters.md): only tone keys lock the word, because `ooo` is Vietnamese too.
