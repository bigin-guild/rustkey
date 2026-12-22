# A Quick key pressed again ends as the screen shows

## Why

**Request (verbatim):** làm đi

The answer to the question that closed [the word end follows the screen](2026-12-22-s-word-end-follows-screen.md): "anh có đồng ý đổi các dòng test Quick (`ccc` → `cc`, `tttooi` → `ttôi`, `ww` → `w`) để hoàn tất mục 1 không?" With Quick Telex or Quick consonants on, pressing the key again undoes its pair on the screen (`ccc` shows `cc`), but the word end gave every key back (`ccc`). This is the last case of the owner's rule that one more press gives back what was typed before the change (prd.md § 6).

**The user's words:** "làm đi", to that question.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A Quick Telex pair undone by a third key (`ccc`, `ttt`…), and `w` pressed twice to start a word with Quick consonants, end as shown unless the typed keys are one of the 10,000 common English words. | Protecting them with the 100,000-word list | That list holds `ccc` and `ww`, which the owner asked to end as `cc` and `w`. |
| A Quick final consonant undone by a second key (`g`, `h`, `k` after a vowel: `tahh` shows `tah`) ends as shown unless the typed keys are on the 100,000-word list. | The same 10,000-word rule | Real English words end this way (`agg`, `ahh`, `egg`), and `agg` is pinned by `quick_consonants_cases.tsv`. |
| The rows `ccc` → `ccc`, `tttooi` → `tttooi` (`quick_telex_cases.tsv`, its word-end rows) and `ww` → `ww` (`quick_consonants_cases.tsv`, its word-end rows) are removed; their new results are in `word_end_follows_screen.tsv`. | Keeping them | The owner reversed them. |

**Measured** (as `knowledge/gotchas/telex-undo-vs-double-letters.md` asks before a word-end rule changes), `origin/main` against this branch, so it covers the day's four changes: the 97,592 words of `english_100k.txt` in Telex (lowercase, capitalised, capitals), Quick and VNI (lowercase, capitals), 585,552 rows, and the 8,855 syllables of `vietnamese_syllables.txt` typed the same ways, 61,985 rows. English: 74 rows changed, all a run of three or more of one key (`aaa`, `ooo`, `ddd`, Quick `ccc`, `ww`) or capitals with no vowel and `DD` (`DDR`, `TDD`, `FDD`); no ordinary word. Vietnamese: no lowercase or capitalised syllable changed except entries typed with three in a row (`meeemf`, `seeex`, `tddd`, Quick `markka`); 104 rows in capitals now keep their marks (`BLÔ`, `KRÔNG`, `HĐND`). The first run showed a run a fourth key marked again ending as its keys (`coooongs`, shown `coống`); it now ends as shown again, with rows in `word_end_follows_screen.tsv`.

**Bug:** `rustkey type --quick ccc` prints `ccc` (screen `cc`); `type --quick tttooi` prints `tttooi` (screen `ttôi`). Root cause: `Engine::undone_keys` (`rust/engine/src/buffer.rs`) leaves Quick keys out, so the word end takes the typed keys.

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** Given Quick Telex or Quick consonants on and a pair undone by its key pressed again, when the word ends, then it ends as shown (`ccc` → `cc`, `CCc` → `Cc`, `tttooi` → `ttôi`, `ww` → `w`, `tahh` → `tah`), unless the typed keys are an English word (`agg`, `ff`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/word_end_follows_screen.rs › a_quick_key_pressed_again_ends_as_shown | `cargo test --manifest-path rust/engine/Cargo.toml --test word_end_follows_screen a_quick_key_pressed_again_ends_as_shown` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md (Quick Telex paragraph), CHANGELOG.md, knowledge/gotchas/telex-undo-vs-double-letters.md (rewritten to the current rules); no privacy claim changes
- [x] The change's record links the PRD section it implements — prd.md § 6, in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type --quick`: ccc→cc tttooi→ttôi ww→w tahh→tah agg→agg ff→ff apple→apple ccos→chó

## Must never break

- English words typed with Quick on come back as typed (`apple`, `attack`, `letter`, `happy`, `connect`, `agg`, `egg`, `ff`: the Quick corpora and `other_words_end_as_before`).
- Words typed with Quick off end as before.

## Out of scope

- Four of a Quick key (`cccc`).

## Review

No review ran: no trigger fired.
