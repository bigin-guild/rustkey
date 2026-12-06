# An English word whose rendering is no real syllable comes back as typed

## Why

**Request (verbatim):** "mỏe and rơ isnt correct vietnamese words, should we check spelling when typing to priority when typing mixed english and vietnamese?"

The user's report from Orca: typing "one more row" gives "one mỏe rơ". A word ending keeps its Telex or VNI rendering whenever the rendering follows Vietnamese spelling rules, so "mỏe" (m + oe + hỏi) stands although no such syllable exists, and "more" isn't on the English list. The user chose (2026-12-06) "Real-syllable list": the engine knows which syllables Vietnamese actually uses, from Hồ Ngọc Đức's Viet74K word list ("Use Viet74K", 2026-12-06). Review round 1 found that restoring every syllable the list lacks made common words untypeable (ừm, ờm, ừa, ùi: Escape gives the raw keys too), so the user chose (2026-12-06) "Only English keys": a Telex word comes back as typed when its rendering is no syllable on the list **and** its keys are an English word, so every such English word is fixed at once instead of word by word, and a Vietnamese syllable the list lacks still types. It is auto-restore, prd.md § 6.1 and § 6.3.

"rơ" (rơ lưỡi) and "rớ" are real syllables, so "row" and "rows" keep their rendering and need Escape, as before.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `rust/engine/data/vietnamese_syllables.txt` lists every syllable of Viet74K written in Vietnamese letters (loanwords with f, j, w or z dropped), one per line: its letters with vowel marks and no tone, then the tone as a digit (0 none, 1 sắc, 2 huyền, 3 hỏi, 4 ngã, 5 nặng). `scripts/gen-syllables.py` writes it from Viet74K.txt, adding a few syllables the list lacks (Nguyễn, Duẩn, ừm, ưm, ờm, ừa, ùi, chời, and the chat words ẻ, ẻm, kô) and the other spelling of i/y after b, h, k, l, m, s, t, v (kĩ, kỹ). 8,855 lines, about 56 KB | Rendered strings (`hòa`) | One entry covers the old and new tone placement, and it matches what the engine holds: the marked letters and the tone |
| At a Telex word end, after the English list and before the spelling-rule check: when the rendering follows the spelling rules, is not on the syllable list, and the keys are one of the 97,592 dictionary English words (`english_100k.txt`), the keys come back. `is_valid_word` itself is unchanged | Every non-syllable comes back (the first choice) | Round 1 (H1): a real syllable missing from the list became untypeable, Escape included. Requiring English keys keeps the fix for English words, and a gap in the list costs nothing unless its Telex keys spell an English word |
| VNI is unchanged | The same rule for VNI | VNI keys hold digits, so they are never an English word |
| The list is embedded with `include_str!`, split and sorted once at start-up next to the English dictionaries (`load_dictionary`), and searched by binary search | A `HashSet` | The pattern the English lists already use; a search over 9,000 entries is well under a microsecond |
| Viet74K's licence is "GNU General Public License" without a version, which under the GPL lets Rustkey take it under v3. Credited in ATTRIBUTION.md with that reasoning | GPL-2.0-only reading | The user's choice, 2026-12-06 |
| A syllable missing from the list keeps its rendering unless its keys are an English word; then it comes back as typed, and it is added to the generator's `EXTRA` list when reported | Restoring every missing syllable | See the rule above |

## Acceptance criteria

- **AC-001** Given Telex, when the user types `more` (or `mores`) and a space, then it stays as typed (no `mỏe`); keys that are no English word keep their rendering even when it is no listed syllable (`moer` → mỏe, `uwmf` → ừm, `owmf` → ờm), and so do English keys whose rendering is a listed chat word (`er` → ẻ, `emr` → ẻm); a capitalised word restores the same way (`More`); VNI keeps its rendering (`moe3` → mỏe).
- **AC-002** Given the syllable list, then every syllable in the existing corpora that a Vietnamese word renders is on it, so no Vietnamese word in the corpora comes back as typed.
- **AC-003** Given the syllable list, then real syllables in either tone placement are on it (hòa, việt, người, khuya, giữ, xăng, quyền, ừm, ờm), renderings Vietnamese doesn't use are not (mỏe, bỏe), and the i/y alternate exists only after consonants that take both (no chy, try, gy, nhỳ).
- **AC-004** Given the data file, then each line is lowercase Vietnamese letters and a tone digit, the lines are sorted and unique, and `scripts/gen-syllables.py` reproduces the file from Viet74K.txt.
- **AC-005** Given a word end, then the lookup adds no measurable latency: the engine's key-latency measurement stays within its budget.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/auto_restore_corpus.rs › syl_001_a_rendering_that_is_no_real_syllable_comes_back_as_typed (rows SYL-001 of auto_restore_cases.tsv); rust/engine/tests/vni_corpus.rs › syl_001_vni_keeps_its_rendering (rows SYL-001 of vni_cases.tsv) | `cargo test --manifest-path rust/engine/Cargo.toml syl_001` |
| AC-002 | manual | the full `cargo test` of both packages and `scripts/test-shell.sh` pass, with every existing corpus row; `scripts/gen-syllables.py`'s input checked against every Vietnamese word in the corpora and 140 common name syllables (all present but Đắk and Lắk, whose final k the spelling rules already refuse) |
| AC-003 | rust/engine/src/auto_restore.rs › tests::real_syllables | `cargo test --manifest-path rust/engine/Cargo.toml --lib real_syllables` |
| AC-004 | rust/engine/src/auto_restore.rs › tests::syllable_list_is_sorted_lowercase; the generator rerun by hand against Viet74K.txt | `cargo test --manifest-path rust/engine/Cargo.toml --lib syllable_list_is_sorted_lowercase` |
| AC-005 | manual | `rust/engine/tests/performance.rs › word_ends_stay_within_budget` timed with `--release -- --nocapture`: 0.0003 ms per key before the change and after it (budget 1 ms) |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (English words), ATTRIBUTION.md (the Viet74K notice, checked by `scripts/test-notices.sh`), CHANGELOG, todo; no privacy claim changed (the list is compiled in and nothing typed is stored)
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 6.1 and § 6.3
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type`: one → one, more → more, row → rơ, moer → mỏe, uwmf → ừm, owmf → ờm, uwaf → ừa, uif → ùi, chowif → chời, Nguyeenx → Nguyễn, vieetj → việt, sees → sees

## Must never break

- A Vietnamese word in the corpora keeps its rendering.
- The engine stays pure `std`, with no file or network access: the list is compiled in.
- Typed text is never logged or stored.

## Out of scope

- A user-editable list of extra syllables.
- Words of more than one syllable (the engine decides one syllable at a time).
- Changing the English list or the dictionary.
- Đắk Lắk and other minority-language spellings the spelling rules refuse.

## Review

**What fired:** Code (an engine change, a data file and a generator). UI didn't fire (no `macos/Sources` change). Security didn't fire: risk is low, with no untrusted input reaching a shell, a path or a database. The data file was checked for its licence instead.

**Round 1.** `sdlc:code-reviewer` FAIL.
- H1 (high), fixed by changing the rule: restoring every syllable the list lacked made common words untypeable (ừm, ờm, ừa, ùi, chời, Duẩn), because Escape also gives the raw keys. The user chose "Only English keys" (2026-12-06): the keys come back only when they are a dictionary English word. `is_valid_word` is unchanged, and those syllables were added to the generator's EXTRA list.
- L1, fixed: the i/y alternate is now only added after b h k l m s t v.
- L3, fixed: the generator fails on a bad EXTRA entry, writes to a path resolved from its own file, and splits on any non-word character.
- F1, F2, F4, fixed.
- L2, ticketed in todo.md: the English-list triage test could use the stronger check.

**Round 2.** `sdlc:code-reviewer` PASS.
- M1 (medium), handled: a syllable the list lacks, typed with dictionary-English keys, now comes back as typed. I probed all 97,592 dictionary words before and after the change: 948 words change, across 757 renderings. I read the renderings: the real words were ẻ (`er`), ẻm (`emr`, `erm`) and the chat kô (`koo`), now in EXTRA with corpus rows. The rest (bỏe, pấn, gỷ…) are no Vietnamese words.
- L4, fixed: known_limitations.tsv now lists `rows` → rớ in place of `sees`.
- L5, fixed: `More` → More row.
- F3 (the tone escapes) and F5 (the data comment), fixed.
- F2', fixed: the README wording.
- The fixes after round 2 are data, test rows and wording. I checked them by verify, the full test runs and the probe, without a third round.

**Drift:** in Deviations: four test edits made for the first rule were reverted under the second; `rows` replaces `sees` in the learned-word tests; the new branch is in `buffer.rs`.

**Manual checks:**
- AC-002: the full `cargo test` of both packages and `scripts/test-shell.sh` pass. Every Vietnamese word in the corpora is on the list, and so are 140 common name syllables except Đắk and Lắk, whose final k the spelling rules refuse.
- AC-005: `word_ends_stay_within_budget` gives 0.0003 ms per key before and after.

**Lessons filed:** none new.
