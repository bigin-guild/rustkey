# The word end follows the screen for undo keys and capital abbreviations

## Why

**Request (verbatim):** ok, làm cả 4 mục, đồng thời chạy code-health để đảm bảo mọi thứ vẫn đang ở trạng thái tốt nhất

The four items come from a review of the word-end rules after [capital abbreviations](2026-12-22-s-caps-abbreviations.md)
and [the third press](2026-12-22-s-caps-stroke-undo.md) (prd.md § 6):

1. An undo by `w` ended as the keys though the screen showed the undo (`tuww` showed `tuw`, ended `tuww`). The review listed Quick pairs too; see Decisions.
2. Four of a doubled key in a row ended as three (`AAAA` → `AAA`), matching neither the screen nor the keys, and a third press in mixed case dropped the wrong letter (`DDdl` showed `Ddl`, ended `DDl`).
3. The third-press rule sat in two branches with different exceptions.
4. A capital abbreviation with a marked vowel gave its keys back (`BCHTƯ`, `ƯCLN`).

**The user's words:** "ok, làm cả 4 mục" in answer to the review's four proposals.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A word in which a second `w` undid a horn or breve ends as the screen shows it, unless the typed keys are on the 100,000-word English list (`powwow`). Quick pairs are left as they are. | Always dropping it; doing the same for a Quick key pressed again | Dropping an undo key unconditionally once cost thousands of English words a letter (`knowledge/gotchas/telex-undo-vs-double-letters.md`). The Quick features' own tests pin an undone pair to end as its keys (`ccc`, `tttooi`, `ww` in `quick_telex_cases.tsv` and `quick_consonants_cases.tsv`), so that part of the review's first item is not done: it needs the owner to reverse those rows. |
| The third press (three `a`, `e`, `o` or `d` in a row, the third an undo: `aaa`, `ddd`) is found in one place and always goes, except in a word on the common English list (`ieee`). It applies only when the run ends on an undo, so `AAAAA` (shown `AAA`) ends `AAA` and `AAAA` (shown `AÂ`) ends as its keys because they are on the 100,000-word list; a run a fourth key marked again otherwise ends as shown (`coooongs` → `coống`, `awww` → `ăw`), as it did before (corrected in [the Quick change](2026-12-22-s-quick-undo-as-shown.md) after measuring the word lists). | Keeping "the middle of three goes" for every key | That rule is for a tone key (`passs`); on a doubled key it turned four keys into three. |
| The key dropped is the one before the undo key, compared ignoring case | Dropping the undo key itself | The screen keeps the first key's letter and the undo key's: `DDdl` shows `Ddl`, `PaSss` shows `Pass`. |
| A capital abbreviation is: two or more letters, all capitals, no tone, and either no vowel and a `Đ`, or (three letters or more) exactly one vowel, which carries a mark (`Ư`, `Ô`, `Â`…), no syllable, and keys on no English list. It is read from the engine's letters, not rebuilt from the keys. | Any capitals word on no English list | A capitals word the lists lack (`WEBHOOK` → `WEBHÔK`) must still come back as typed; one marked vowel among consonants is what an abbreviation looks like (`ƯCLN`, `BCHTƯ`). Two letters are left out so a VNI code (`A6B` is three keys, two letters) stays as typed. |
| With no vowel, any capitals word with a `Đ` keeps the screen, whatever case the two `d` keys had and whatever else was undone (`DdL` → `ĐL`, `DDDD` → `DĐ`) | Requiring the exact keys `DD` | The screen shows capitals; the rule now reads the screen's letters. |

**Bug:** `rustkey type tuww` prints `tuww` (screen `tuw`); `type AAAA` prints `AAA`; `type DDdl` prints `DDl` (screen `Ddl`); `type BCHTUW` prints `BCHTUW` (screen `BCHTƯ`). Root cause, all in `Engine::end_word_with` (`rust/engine/src/buffer.rs`): the undone spelling dropped only doubled tone keys; "the middle key of three goes" ran for every undo key; keys were compared with their case in one filter and without in another; the abbreviation rule asked for no vowel.

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** Given a horn or breve undone by a second `w`, in keys that are no English word, when the word ends, then it ends as shown (`tuww` → `tuw`, `uww` → `uw`, `aww` → `aw`).
- **AC-002** Given a doubled key pressed four or five times, or a third press or a tone undo typed in mixed case, when the word ends, then it ends as shown, or as the keys when the screen is no syllable (`AAAAA` → `AAA`, `AAAA` → `AAAA`, `awww` → `ăw`, `DDDD` → `DĐ`, `DDdl` → `Ddl`, `PaSss` → `Pass`).
- **AC-003** Given a word in capitals of three letters or more with one vowel, which carries a mark, whose keys are no English word, when it ends, then it stays as shown (`UWCLN` → `ƯCLN`, `BCHTUW` → `BCHTƯ`, VNI `U7CLN` → `ƯCLN`); and capitals with no vowel and a `Đ` stay as shown however the keys were cased (`DdL` → `ĐL`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/word_end_follows_screen.rs › ac_001_an_undone_w_ends_as_shown | `cargo test --manifest-path rust/engine/Cargo.toml --test word_end_follows_screen ac_001` |
| AC-002 | rust/engine/tests/word_end_follows_screen.rs › ac_002_long_runs_and_mixed_case_end_as_keys_or_as_shown | `cargo test --manifest-path rust/engine/Cargo.toml --test word_end_follows_screen ac_002` |
| AC-003 | rust/engine/tests/word_end_follows_screen.rs › ac_003_a_capital_abbreviation_keeps_its_marked_letter | `cargo test --manifest-path rust/engine/Cargo.toml --test word_end_follows_screen ac_003` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md (word-end paragraph), CHANGELOG.md, knowledge/gotchas/telex-undo-vs-double-letters.md, and the UWCLN row removed from known_limitations.tsv; no privacy claim changes
- [x] The change's record links the PRD section it implements — prd.md § 6, in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type`: tuww→tuw aww→aw powwow→powwow AAAA→AAAA AAAAA→AAA DDdl→Ddl PaSss→Pass UWCLN→ƯCLN BCHTUW→BCHTƯ DdL→ĐL WEBHOOK→WEBHOOK IOS→IOS DDL→ĐL DDDL→DDL mass→mass vni U7CLN→ƯCLN A6B→A6B

## Must never break

- English words keep their letters (`other_words_end_as_before`, and the earlier corpora: `double_letters.tsv`, `undo_english.tsv`, `english_common_words.tsv`): `powwow`, `mass`, `error`, `ieee`, and capitals `IOS`, `AWS`, `UX`, `UFO`, `WEBHOOK`, `ERROR`.
- The two earlier changes' rows: `DDL` → `ĐL`, `DDDL` → `DDL`, `aaa` → `aa`.
- Lowercase and mixed-case words are no abbreviation (`uwcln`, `Uwcln`); a VNI code of two letters stays (`A6B`).
- The word end stays inside the 1 ms key budget (`rust/engine/tests/performance.rs`).

## Out of scope

- A Quick key pressed again to undo its pair: the word still ends as its keys (`ccc`, `tahh`, `tttooi`, `ww`), as the Quick tests pin.
- VNI `D999L` (shown `Đ9L`, ends `D99L`) and four of a Quick key (`cccc`).
- English abbreviations whose rendering is a syllable (`USA` → `ÚA`, `OS` → `Ó`): the same class as `rows` → `rớ` in `known_limitations.tsv`.

## Review

No review ran: no trigger fired.
