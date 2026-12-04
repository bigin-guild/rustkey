# A cancelled tone keeps what is on screen: befforr. → befor.

## Why

**Request (verbatim):** "first f turn to sylabus, second f make it gone -> bef, the first r also turn to sylabus and second r turn to befor, but next . or , turn it to befforr"

Then, mid-build: "why dont correct to the english words? such as tooolbarr -> toolbar"

**Proof:** `rustkey type "befforr."` prints `befforr.`; the screen showed `befor` before the `.`. `tooolbarr` and `toolbarr` end as typed, not `toolbar`.

**Root cause:** at word end, `Engine::end_word` (`rust/engine/src/buffer.rs`) restores the typed keys whenever the rendering is not a valid Vietnamese syllable, and drops the cancel keys only when that gives a top-10,000 English word (the `telex-undo-english` change). A cancelled tone and an English double letter are the same keys (`knowledge/gotchas/telex-undo-vs-double-letters.md`), so a word that is neither (`befor`) gets the keys back, cancel keys included.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| With a cancelled tone key in an invalid word, keep the screen text unless the typed keys spell a word in Gõ Nhanh's 100k English list (letters only, 97,592 words, sorted, binary search) | Always keeping the screen text | Measured: 4,237 of the 100k English words lose a letter (`berry` → `bery`, `cherry` → `chery`, `gossip` → `gosip`); chosen by the user, 2026-12-04 |
| | Keeping the typed keys (today) | `befforr.` ends as `befforr.`, not what the screen showed |
| When the typed keys are not in the 100k list but the spelling without the cancelled tone keys is, that spelling wins (`toolbarr` → `toolbar`) | Going straight to the screen text | The screen shows `tôlbar` for `toolbarr` (its `oo` is a circumflex); the user asked for the English word |
| The existing rule runs first: a cancel key whose removal gives a top-10,000 word still gives that word (`carr` → `car`, `dessert` → `desert`) | Letting the 100k list override it | `carr` is in the 100k list (a surname), so `carr` would stop giving `car` |
| The list is split into a sorted `Vec` once, on the first `Engine::new` | Splitting it at the first word end | The first word end would pay the split inside the key path (constitution IV) |

## Acceptance criteria

- **AC-001** prd.md §6.1: Given a word with a cancelled tone key that renders no valid syllable and whose typed keys are not an English word, when the word ends, then the spelling without the cancelled tone keys is used when it is an English word, else the screen text: `toolbarr` → `toolbar`, `tooolbarr` → `toolbar`, `befforr` → `befor`, `Befforr` → `Befor`, `cerrt` → `cert`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/undo_english_corpus.rs` › `ac_001_a_cancelled_tone_keeps_the_screen` | `cargo test --manifest-path rust/engine/Cargo.toml --test undo_english_corpus ac_001_a_cancelled` |

## Must never break

- English words with a real double letter keep it, top 10,000 or not: `different`, `mass`, `berry`, `cherry`, `gossip`, `bliss`, `compass`, `concession`, `tariffs` (`undo_english_corpus.rs` › the KEEP rows).
- A cancel key whose removal gives a common English word still drops: `carr` → `car`, `worrk` → `work`.
- Vietnamese words are unchanged (the Telex, auto-restore and Gõ Nhanh Vietnamese lists).
- Key handling stays under 1 ms (`performance.rs`).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's English words section gives the new order; ATTRIBUTION.md names the 100k list
- [x] The change's record links the PRD section it implements — AC-001 cites prd.md §6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "tooolbarr toolbarr befforr cerrt berry carr worrk different dessert"` prints `toolbar toolbar befor cert berry car work different desert`. Gõ Nhanh's lists: English 100k unchanged at 97.52%, Vietnamese unchanged. The first `Engine::new` splits the list in 5.3 ms (release, once per process, before any key); a `befforr` word costs 0.1 ms in release

## Out of scope

- Words outside the 100k list with a real double tone letter (rare names, jargon) lose a letter; Escape restores and learns them. Measured by building the list from the top 50,000 words only: 2,318 of the words ranked 50,001–100,000 lost a letter (`abyssal` → `abysal`), about 5% of rare words.
- `dessert` still ends as `desert` (`known_limitations.tsv`).

## Review

No review ran: no trigger fired.
