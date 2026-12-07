# A tone Vietnamese can't spell on a c, ch, p or t ending is typed as a plain key

## Why

**Request (verbatim):** "do you check spelling when typing VNI? i type EC2 ÈC show up", then "go ahead" to the proposed fix.

**Proof:** through the engine FFI, VNI `E`, `C`, `2` shows `ÈC`, and Telex `ECF` does the same. The word only goes back to `EC2` when it ends. If nothing ends it (the end of a line, a click elsewhere), `ÈC` stays.

**Root cause:** `press_tone` (Telex) and `vni_tone` (VNI) place any tone on any word that has a vowel. The rule that a syllable ending in a stop (c, ch, p, t) takes only sắc or nặng is in `is_valid_word`, and only the word-end check reads it.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A huyền, hỏi or ngã key is a plain character when the word, read without a tone, is a valid syllable ending in c, ch, p or t | Checking the whole spelling on every tone key | Other invalid words keep today's behaviour; only the case Vietnamese never allows changes |
| The check sits in `auto_restore.rs` beside `is_valid_word`, sharing its stop-final test | A second copy of the rule in `telex.rs` | One place says which tones a stop ending takes |
| A tone typed before the final consonant (`hofc`) is left alone | Removing the tone when c, ch, p or t arrives | That rewrites letters already on screen; the word end already restores it |

## Acceptance criteria

- **AC-001** Given VNI, when 2, 3 or 4 is typed on a syllable ending in c, ch, p or t (`EC2`, `hoc4`, `sach2`), then the digit is typed as a digit and no tone shows; 1 and 5 still place sắc and nặng (`ec1` → éc).
- **AC-002** Given Telex, when f, r or x is typed on such a syllable (`ECF`, `matr`, `hopx`), then the letter is typed as a letter; s and j still place sắc and nặng.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/stop_final_tones.rs › ac_001_vni_refuses_the_tone_while_typing | `cargo test --manifest-path rust/engine/Cargo.toml --test stop_final_tones -- ac_001_vni_refuses_the_tone_while_typing` |
| AC-002 | rust/engine/tests/stop_final_tones.rs › ac_002_telex_refuses_the_tone_while_typing | `cargo test --manifest-path rust/engine/Cargo.toml --test stop_final_tones -- ac_002_telex_refuses_the_tone_while_typing` |

## Must never break

- What every word becomes at its end stays as before (`word_end_is_unchanged` in the same file, and no word on Gõ Nhanh's English or Telex pair lists that came out right before comes out wrong now).
- Sắc and nặng on stop endings (`học`, `mát`, `éc`), and every tone on other endings.
- No allocation on the key path (`engine_allocs`).

## Out of scope

- A tone typed before the stop consonant (`hofc` shows hòc until the word ends).
- Other spelling checks while typing.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased)
- [x] The change's record links the PRD section it implements — n/a: a bug the user reported (## Why); the spelling rule is the one `is_valid_word` already applies at the word's end
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the FFI trace the app's calls use: VNI `E`, `C`, `2` shows EC2 at every key (was ÈC), `ec1` still gives éc

## Results

- **Word lists (Gõ Nhanh), against `main`:** Telex pairs 30,326 of 30,336, the same words as before. English 96,132 of 97,592 end as typed, 14 more than before (`motors`, `testers`, `etfs`, `expres`…) and none fewer.
- **The allow list of English words that render a real syllable** loses `meters` and `metres`: `mêtr` no longer takes hỏi, so they no longer pass through `mết`.
- **Latency** (`rustkey-bench`, 200 iterations): telex p50 165 → 132 ns per key, prose 146 → 107 ns; the gap is run-order noise, both well under a microsecond.

## Review

No review ran: no trigger fired.
