# Capital abbreviations keep their Đ

## Why

**Request (verbatim):** khi người dùng viết tắt thì bỏ qua kiểm tra lỗi chính tả và từ điển, vd DDL D9L cần giữ nguyên là ĐL

Vietnamese abbreviations written in capitals (`ĐL`, `HĐND`, `BĐS`, `QĐ`) are no syllable, so the word end
read them as "not Vietnamese" and gave the keys back: `DDL` showed `ĐL` while typing and became `DDL` at
Space (`D9L` in VNI). Only `ĐH` and `ĐT` survived, because the chat-word list happens to hold them. This
implements prd.md § 6 (auto-restore): an abbreviation is neither a misspelt syllable nor an English word.

**The user's words:** None asked.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| An abbreviation is a word of two or more letters, all capitals, with no vowel, whose only change from the keys is the stroke (`DD` in Telex, `D9` in VNI → `Đ`). It skips the syllable check and every English list. | Every all-capitals word | `ERROR`, `TEXT`, `README`, `IOS`, `AWS` are typed in capitals too; without the English lists they would end as `TẼT` and the like. A word with no vowel can't be a syllable or carry a tone, so nothing else is at stake. |
| Capitals only | Lowercase `ddl` → `đl` | The request's example is capitals; lowercase short forms are the chat-word list's job, which keeps `ddm` as typed on purpose. |
| English abbreviations with no vowel and `DD` now show the stroke: `DDL`, `DDR`, `HDD`, `TDD` → `ĐL`, `ĐR`, `HĐ`, `TĐ` | Keeping them by a list | The request names `DDL` itself as one that must give `ĐL`; Escape gives the keys back, and twice learns the word. |
| VNI's `9` also strokes a `d` just before it when the word doesn't start with `d` (`HD9ND` shows `HĐND`) | Stroking only at the word end | VNI stroked only a leading `d`, so the screen never showed `HĐND`; Telex's `dd` already works anywhere. A word that isn't an abbreviation still ends as its keys (`ad9`). |
| A shortcut from the abbreviations list on the same keys still expands first | — | A user's own shortcut is the more specific choice, as for chat words. |

**Bug:** `cargo run --manifest-path rust/engine/Cargo.toml -- type DDL` prints `DDL` (and `type --vni D9L` prints `D9L`). Root cause: `Engine::end_word_with` (`rust/engine/src/buffer.rs`) sends every rendering that isn't a valid syllable to the raw-keys restore; nothing recognises an abbreviation.

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** Telex: given a word typed in capitals with no vowel and one or more `DD`, when the word ends, then it stays as shown with `Đ` (`DDL` → `ĐL`, `HDDND` → `HĐND`, `BDDS` → `BĐS`, `CDD` → `CĐ`).
- **AC-002** VNI: the same for `D9` (`D9L` → `ĐL`, `HD9ND` → `HĐND`, `CD9` → `CĐ`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/caps_abbreviations.rs › ac_001_telex_capital_abbreviations_keep_the_stroke | `cargo test --manifest-path rust/engine/Cargo.toml --test caps_abbreviations ac_001` |
| AC-002 | rust/engine/tests/caps_abbreviations.rs › ac_002_vni_capital_abbreviations_keep_the_stroke | `cargo test --manifest-path rust/engine/Cargo.toml --test caps_abbreviations ac_002` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md (word-end paragraph) and CHANGELOG.md; no privacy claim changes
- [x] The change's record links the PRD section it implements — prd.md § 6, in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type DDL` → `ĐL`, `type HDDND` → `HĐND`, `type --vni D9L` → `ĐL`, `type --vni HD9ND` → `HĐND`; `type ERROR`, `type ADD`, `type ddl`, `type --vni ad9` unchanged

## Must never break

- Words that end as before (the corpus's `KEEP` rows, test `other_words_end_as_before`): lowercase and mixed case (`ddl`, `Ddl`, `DdL`), a lone `DD`, an undone stroke (`DDD`, `DDDL`, VNI `D99L`), capitals with a vowel (`ADD`, `ERROR`, `TEXT`, `DDOS` → `ĐÓ`), and capitals with no stroke (`CCTV`, `CSS`).
- Escape still returns the typed keys (`DDL`).
- The word end stays inside the 1 ms key budget (`rust/engine/tests/performance.rs`, run by the full suite).

## Out of scope

- Abbreviations with a vowel that isn't a syllable (`ƯCLN` typed `UWCLN`): English words in capitals look the same to the engine. Listed in `known_limitations.tsv`.
- Lowercase abbreviations beyond the chat-word list.

## Review

No review ran: no trigger fired.
