# English words end as typed: stop-final tones and Telex undo

## Why

**Request (verbatim):** "when i type cert it changed to cẻt, but when i type another r, it turrn to cerrt"

Two engine bugs at word end corrupt English words typed in Vietnamese mode (prd.md §6.1, §6.2):

- `cert` + Space stays `cẻt`. The syllable check ignores the tone, but a syllable ending in a stop consonant (`c`, `ch`, `p`, `t`) can only carry sắc or nặng in Vietnamese, so `cẻt` is not a Vietnamese word and should have been restored to `cert`.
- Pressing `r` again to undo the tone (`cerrt`, or `certr`) gives back the raw keys at word end, *including the undo key*: `cerrt` → `cerrt`, `carr` → `carr`. The undo key is a Telex command, not a letter the user meant to type.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Huyền, hỏi or ngã on a syllable whose final is `c`, `ch`, `p` or `t` makes it invalid, so the word-end restore fires | A per-word English list entry for `cert` | The rule is Vietnamese phonotactics and covers every such word (`dirt`, `hurt`, `torch`, `left`, `soft`) at once |
| A restored word drops each key that cancelled a Telex transform (the repeated tone key, the third `a`/`e`/`o`/`d`, the second `w`) | Keeping the rendering whenever an undo happened | The rendering moves the undo letter to the end (`certr` renders `cetr`); dropping the cancel key gives `cert` for both `cerrt` and `certr` |
| The English list is still checked against the raw keys first and restores them whole | Checking the list after dropping cancel keys | `class` is typed `c-l-a-s-s`, where the second `s` cancels the tone; the list must keep winning there |

## Acceptance criteria

- **AC-001** prd.md §6.2: Given a word whose rendering puts huyền, hỏi or ngã on a syllable ending in `c`, `ch`, `p` or `t` (`cert`, `dirt`, `hurt`, `burp`, `torch`, `left`, `soft`), when the word ends, then the typed keys come back; Vietnamese stop-final words with sắc or nặng (`hocj` → `học`, `vieets` → `viết`, `sachs` → `sách`, `dduwowcj` → `được`) keep their rendering.
- **AC-002** prd.md §6.1: Given a word in which a Telex transform was undone by repeating its key (`cerrt`, `certr`, `carr`, `dirrt`, `passs`), when the word is restored at word end, then the result is the typed keys without the undo key (`cert`, `cert`, `car`, `dirt`, `pass`); a word on the English list still comes back exactly as typed (`class`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/word_end_corpus.rs` › `ac_001_stop_final_tones` | `cargo test --manifest-path rust/engine/Cargo.toml --test word_end_corpus ac_001` |
| AC-002 | `rust/engine/tests/word_end_corpus.rs` › `ac_002_undo_keys_are_dropped` | `cargo test --manifest-path rust/engine/Cargo.toml --test word_end_corpus ac_002` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's English words section names the stop-final rule and the dropped undo key
- [x] The change's record links the PRD section it implements — AC-001 cites prd.md §6.2, AC-002 §6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "cert cerrt certr carr class hocj vieejt"` prints `cert cert cert car class học việt`; `Rustkey.app` rebuilt with the fix

## Must never break

- Vietnamese words keep their rendering at word end; only invalid syllables and English-list words are restored (constitution VI).
- Escape still returns the exact raw keys, undo keys included.
- Typing while the word is open is unchanged: `cert` still shows `cẻt` until the word ends.

## Out of scope

- Mid-word rendering of an undo (`certr` shows `cetr` until Space), which follows the usual Telex convention.
- A tone replaced by another tone (`cars` → `cá`): the rendering is valid Vietnamese, so it is a known limitation like `sees`.
- After backspacing the literal letter of an undone tone, the first tone key stays in the raw keys (Escape then returns it); a separate fix.

## Review

No review ran: low risk, no trigger fired (no public surface, 3 source files, no UI path); every AC red then green (verify.py). The engine latency test (performance.rs) still passes with the word-end change.
