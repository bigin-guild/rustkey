# `ee`, `oo` and `aa` reach the vowel group: tiếng, việt, hôm

## Why

**Request (verbatim):** "tienges -> tiếng", then "homo musst be hôm".

**Proof:** `rustkey type "tienges vietej homo"` prints `tienges vietej homo`. A Telex user expects `tiếng việt hôm`, as in UniKey (prd.md §5.2, "flexible typing order").

**Root cause:** `Word::press_doubling` (`rust/engine/src/telex.rs`) adds the circumflex only when the previous letter is the same vowel (`ee` → ê). Once a final consonant or a glide follows the vowel, the second `e`/`o`/`a` is just another letter. `w` already reaches back this way (`w_targets`, from the `horn-reach-back` change).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A second `a`/`e`/`o` reaches back over a valid final (c, ch, m, n, ng, nh, p, t) or a trailing glide to the vowel group, and marks it from a fixed table: `a`, `ua`, `ay`, `au`, `uay` → â; `e`, `ie`, `ye`, `ue`, `uye`, `eu`, `ieu`, `yeu` → ê; `o`, `uo`, `oi`, `uoi` → ô | Marking the nearest same letter | Like `w`: the table lists only groups with a Vietnamese reading, and any other group, or a tail that is not a final, keeps the key as a letter (`seven`, `even`, `people` stay) |
| An already marked vowel is left alone and the key becomes a letter | Undoing the circumflex | Same as `w` after a reach-back (horn-reach-back's out of scope) |
| The 15 common English words (Gõ Nhanh's top 10,000) whose reach-back rendering is not a Vietnamese word go on the English list and the triage allow list: data, photo(s), piece(s), gene(s), genre, dense, tense, meters, metres, donor, refuse, papa, ghana | A narrower reach-back rule | `homo` → `hôm` and `photo` are the same shape, so only a list tells them apart (`english-list-collisions.md`) |
| `theme` leaves the English list, and congo, laura, maya, mama, honor and motors stay Vietnamese (`thêm`, `công`, `lẩu`, `mây`, `mâm`, `hổn`, `mốt`), listed in `known_limitations.tsv` | Keeping them English | They render real Vietnamese words; the Vietnamese reading wins and Escape restores the English (constitution VI) |
| `sense` (`sến`) stays English, on the allow list | Dropping it | A common English word; `seens` still types `sến`, like `test`/`text` |

## Acceptance criteria

- **AC-001** prd.md §5.2: Given a vowel group followed by a final consonant or a glide, when its vowel is typed again, then it takes the circumflex: `tienges` → `tiếng`, `vietej` → `việt`, `homo` → `hôm`, `toio` → `tôi`, `muonos` → `muốn`, `chuyene` → `chuyên`, `tuana` → `tuân`, `baya` → `bây`, `saua` → `sâu`, `quene` → `quên`, `gienge` → `giêng`, `yeue` → `yêu`, `kieue` → `kiêu`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/circumflex_corpus.rs` › `ac_001_a_repeated_vowel_reaches_the_group` | `cargo test --manifest-path rust/engine/Cargo.toml --test circumflex_corpus ac_001` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Editing section describes the repeated-vowel reach-back and the English trade-off
- [x] The change's record links the PRD section it implements — AC-001 cites prd.md §5.2, the English guard §6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "tienges vietej homo toio muonos chuyene photo data seven people theme vieejt"` prints `tiếng việt hôm tôi muốn chuyên photo data seven people thêm việt`. On Gõ Nhanh's 30,337 Vietnamese Telex pairs, failures went from 10,588 to 5,139, with none newly broken

## Must never break

- English words keep their letters at word end (prd.md §6.1): `data`, `photo`, `seven`, `even`, `people`, `banana`, `memo`, `tomato`, `home`, `note` (`circumflex_corpus.rs` › `english_words_and_adjacent_doubling_are_kept`); the English common-words and GõViệt corpora still pass.
- Adjacent doubling and its escape are unchanged: `aa` → â, `aaa` ends as `aaa`, `vieejt` → việt (the Telex corpus).
- `w` reach-back is unchanged (the horn corpus).
- Escape returns the exact keys typed.

## Out of scope

- 363 of Gõ Nhanh's 100k English words change (1,967 → 2,330 not ending as typed), almost all names and non-English words outside the top 10,000.
- `dd` typed after other letters (`didd`).
- A repeated vowel after a reach-back (`homoo`) doesn't undo it.

## Review

No review ran: no trigger fired (S, low risk, no public surface, no UI path); AC-001 red then green (verify.py); the engine latency test (performance.rs) passes in the full suite. Measured on Gõ Nhanh's lists: Vietnamese Telex pair failures 10,588 → 5,139 (0 newly broken); English 100k words not ending as typed 1,967 → 2,330, the 25 common ones triaged in Decisions.
