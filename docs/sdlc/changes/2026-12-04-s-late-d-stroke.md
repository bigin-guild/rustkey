# A late `d` strokes the leading `d`: dadjm → đạm, doand → đoan

## Why

**Request (verbatim):** "merge it and fix the late d for đ", after Gõ Nhanh's corpus run showed that 5,120 of the 5,139 failing Vietnamese Telex pairs type `đ` with a `d` later in the word.

**Proof:** `rustkey type "dadjm doand duongdfw"` prints `dadjm doand duongdfw`; a Telex user typing in free order (prd.md §5.2) expects `đạm đoan đường`.

**Root cause:** `Word::press_doubling` (`rust/engine/src/telex.rs`) strokes `d` only when the previous letter is a plain `d` (`dd` → đ). A later `d` is just another letter, so the word renders an invalid syllable and the word-end restore returns the keys.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A `d` strokes the word's first letter when that letter is a plain `d` and the letters after it are a vowel run followed by nothing or a valid final (c, ch, m, n, ng, nh, p, t) | Stroking any leading `d` whatever follows | `đ` is only an initial; requiring a rhyme shape keeps English words like `demand`, `dated` and `divided` as letters while they are typed |
| A late `d` after the initial is already `đ` stays a letter | Undoing the stroke | Same as a repeated vowel after a reach-back (circumflex-reach-back's out of scope) |
| Common English words (top 10,000) whose late-`d` rendering is a valid syllable are triaged like the circumflex change: kept English on the list, or left Vietnamese in `known_limitations.tsv` | A narrower rule | `did` → `đi` and `doand` → `đoan` are the same shape; only a list tells them apart (`english-list-collisions.md`) |

## Acceptance criteria

- **AC-001** prd.md §5.2: Given a word starting with a plain `d`, when a `d` is typed after its vowel group, then the initial becomes `đ`: `dadjm` → `đạm`, `doand` → `đoan`, `datdws` → `đắt`, `dandgw` → `đăng`, `dongdfo` → `đồng`, `duongdfw` → `đường`, `dieemd` → `điêm`, `Dinhdj` → `Định`, `diadj` → `địa`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/stroke_corpus.rs` › `ac_001_a_late_d_strokes_the_initial` | `cargo test --manifest-path rust/engine/Cargo.toml --test stroke_corpus ac_001` |

## Must never break

- Adjacent doubling and its escape: `ddi` → `đi`, `dddi` ends as typed (the Telex and double-letters corpora).
- English words with a second `d` keep their letters at word end: `demand`, `dated`, `divided`, `dead`, `added`, `daddy` (`stroke_corpus.rs` › `english_words_keep_their_d`); the English common-words and GõViệt corpora still pass.
- Escape returns the exact keys typed.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Editing section describes the late-`d` stroke and the five English words
- [x] The change's record links the PRD section it implements — AC-001 cites prd.md §5.2, the English guard §6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "dadjm doand duongdfw Dinhdj did dad demand dated ddi"` prints `đạm đoan đường Định did dad demand dated đi`. On Gõ Nhanh's lists, Vietnamese Telex pairs went from 83.11% to 99.97% passing (the 10 left are deliberate English collisions), and the 22k syllables' first spelling from 97.26% to 99.83%

## Out of scope

- Undoing a stroke with a third `d` typed late.
- 25 of Gõ Nhanh's 100k English words now end in Vietnamese, none in the top 10,000 (`dod` → `đo`, `dodo` → `đô`, `dud` → `đu`, `dads` → `đá`); Escape restores and learns them.

## Review

No review ran: no trigger fired.
