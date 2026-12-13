# Typing `ass` in Telex ends as `as`, and `off` as `of`

## Why

**Request (verbatim):** "tao gõ as -> á, nên thêm s thì nó lại thành ass" (I type `as` → `á`, so I add an `s`, and it turns into `ass`). Earlier: "không thể gõ chữ as telex" (can't type the word `as` in Telex), in every app. Then: "thêm of" (add `of`).

**Proof:** `rustkey type ass` gives `ass`. While typing, the third key shows `as` (the `s` undoes the sắc), then the word end replaces it with `ass`.

**Root cause:** at word end, a tone key pressed twice is dropped only when the word without it is one of the 10,000 most common English words and the typed keys are not (`rust/engine/src/buffer.rs`, the `undone` branch). `ass` is on that list (rank 8,007), so both spellings count and the typed keys win. `as` (rank 9) can't be typed any other way: alone it renders `á`, a real syllable, which stays. `of` is the same: it renders `ò`, and `off` is on the common list (rank 202) and on the built-in English list (`english_words.txt`), which restores the typed keys first.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Drop `ass` from `rust/engine/data/english_common_10k.txt`, and `off` from it and from `english_words.txt` | Picking the more frequent spelling whenever both are common | Of the 12 common-word collisions, that rule also turns `marry` into `mary` |
| The English `ass` and `off` are typed `asss` and `offf` (three in a row end as two) | Keeping them as typed | The user asked for `as` and `of`; `asss` and `offf` already give `ass` and `off` through the 97,592-word dictionary |
| The corpus row `ass` in `english_common_words.tsv` goes | Keeping it | It pinned the behaviour the user asked to change |

## Acceptance criteria

- **AC-001** — Telex keys `ass` end as `as` and `off` as `of`; `asss` ends as `ass` and `offf` as `off`; `less` and `pass` still end as typed.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/double_letters_corpus.rs › undoing_the_tone_on_as_or_of_gives_it | `cargo test --manifest-path rust/engine/Cargo.toml --test double_letters_corpus undoing_the_tone_on_as_or_of_gives_it` |

## Must never break

- Every other row of `english_common_words.tsv` still ends exactly as typed.
- `as` and `of` alone still render `á` and `ò`, real Vietnamese syllables.

## Out of scope

- The other words whose undo spelling collides with a common word (`less`/`les`, `loss`/`los`, `pass`/`pas`).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md (English words), ATTRIBUTION.md, CHANGELOG.md (Unreleased)
- [x] The change's record links the PRD section it implements — [prd.md § 6.1](../prd.md) (English words that render a valid syllable, `as` among them)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type`: `as` → á, `ass` → as, `asss` → ass, `off` → of, `offf` → off, `Off` → Of, `off.` → of., `less` → less, `ass la` → as la

## Review

No review ran: no trigger fired.
