# Typing `theeme` in Telex gives `theme`

## Why

**Request (verbatim):** "không thể gõ theme với telex" (can't type `theme` in Telex). Asked how to resolve it: "gõ theeme ra thême" (typing `theeme` gives `thême`): the user tried the escape and it doesn't work.

`t-h-e-m-e` is also the free-order spelling of **thêm**, so it renders `thêm` by design (`known_limitations.tsv`, [prd.md § 6.3](../prd.md)). The way out in Telex is to repeat the vowel once more to undo the circumflex, as Unikey does: `thêm` + `e` → `theme`.

**Proof:** `theeme` shows `thê`, `thêm`, then `thême` on screen; at word end it becomes `theeme`. Neither is `theme`. Same for `hoomo` (`hômo`), `maama` (`mâma`), `tieenge` (`tiênge`).

**Root cause:** `Word::circumflex_target` (`rust/engine/src/telex.rs`) matches the vowel group by its marked letters (`ê`), against a table of plain groups (`e`). A group that already carries the circumflex matches nothing, so the key is appended as a plain letter instead of undoing the circumflex it would have made. Only the adjacent repeat (`eee`) undoes it today.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A non-adjacent a/e/o that would reach back to a vowel already carrying that circumflex removes it and types the letter (`thêm` + `e` → `theme`) | Putting `theme` on the English list so `t-h-e-m-e` gives `theme` | That breaks `thêm` typed in free order, one of the most common Vietnamese words |
| After the undo the rest of the word is plain letters, as after an undone tone key (`theemes` → themes, not théme) | Leaving tone keys live, as the adjacent undo does (`ooo` → `oo`, boóng) | A vowel after the final consonant is no Vietnamese syllable, so a later `s` can't be a tone; the user: "théme không có nghĩa trong tiếng việt" |
| The word records the key whose circumflex was taken off; at word end, when the typed keys are no English word, the screen text stands (`theeme` → theme) | Leaving that key out of every spelling of the keys | It cut a letter from English words that reach back and undo on the way (`defenses` → defnses, `chromosomes`), which stay as typed |

## Acceptance criteria

- **AC-001** — Telex keys `theeme`, `themee`, `hoomo`, `maama`, `tieenge` show and end as `theme`, `theme`, `homo`, `mama`, `tienge`, and the keys after the undo are plain letters (`theemes`, `themees` → `themes`, `hoomos` → `homos`); `theme` and `theem` still give `thêm` (the `UNDO` rows of `circumflex_cases.tsv`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/circumflex_corpus.rs › a_repeated_vowel_undoes_a_circumflex_it_reaches_back_to | `cargo test --manifest-path rust/engine/Cargo.toml --test circumflex_corpus a_repeated_vowel_undoes_a_circumflex_it_reaches_back_to` |

## Must never break

- Every row of the existing Telex corpora (circumflex reach-back `homo` → hôm, adjacent `eee` → `ee`, ă/â switch).
- `theme` and `theem` still render `thêm`.
- English words that pass through a reach-back on the way (`defenses`, `chromosomes`) still end as typed.

## Out of scope

- Making `t-h-e-m-e` itself give `theme` (it stays `thêm`; Escape still restores it).
- The ă/ơ switch keys (`w` after `â`), unchanged.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md (English words, `theeme`), CHANGELOG.md (Unreleased), `known_limitations.tsv` (theme row)
- [x] The change's record links the PRD section it implements — [prd.md § 6.3](../prd.md) (limits of auto-restore; Telex reach-back)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type`: `theme` → thêm, `theeme` → theme, `themee` → theme, `theeme la` → theme la, `hoomo` → homo, `theem` → thêm, `theemes` → themes, `themees` → themes, `defenses` → defenses, `chromosomes` → chromosomes

Key-path latency (`tests/performance.rs`, release): word ends 0.00012 ms per key, within budget.

## Review

No review ran: no trigger fired.
