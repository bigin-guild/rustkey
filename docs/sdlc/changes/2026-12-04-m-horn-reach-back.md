# `w` marks the vowel group: ơi, ngươi, được

## Why

**Request (verbatim):** "oiw must be ơi, nguoiw -> ngươi"

Telex `w` only marks the letter right before it, so it does nothing after a glide or a final consonant (`oiw`, `nguoiw`, `truongw`, `honw` stay raw), and `uo` + `w` marks only the `o` (`dduowcj` → `đuợc`, `nguowif` → `nguời`). UniKey and every Telex user expect `w` to reach the word's vowel group and `uo` to become `ươ` (prd.md §5.2: ow → ơ, uw → ư, "flexible typing order").

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `w` reaches back over a trailing glide or final consonant to the vowel group, and marks it from a fixed table: `a`→ă, `o`/`u`/`oi`/`ui`/`uu`→first vowel, open `ua`→ư, `oa`→ă, `uo`/`uoi`/`uou`→ươ | Marking the nearest `a`/`o`/`u` | A nearest-letter rule makes `hơa` from `hoaw` and `aư` from `auw`; the table lists only groups with a Vietnamese reading, and any other group keeps `w` as a letter |
| An open `uo` + `w` stays `uơ`, and becomes `ươ` once any letter follows | Always `ươ` | `huơ`, `thuở` and `quơ` are words; no Vietnamese syllable has `uơ` followed by a letter (`được`, `người`, `tương`) |
| The `u` of `qu` and the `i` of `gi` are never part of the group | — | They belong to the initial: `quow` → `quơ`, `quanw` → `quăn` |
| A `w` right after a letter it just marked still undoes the mark | — | The existing Telex escape (`aww` → `aw`) is unchanged |

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** prd.md §5.2: Given a vowel group followed by a glide or final consonant, when `w` is typed, then the group takes its horn or breve: `oiw` → `ơi`, `nguoiw` → `ngươi`, `nguoiwf` → `người`, `tuoiw` → `tươi`, `ruouwj` → `rượu`, `truongw` → `trương`, `honw` → `hơn`, `anw` → `ăn`, `ungw` → `ưng`, `xoanw` → `xoăn`, `cuuws` → `cứu`, `muaw` → `mưa`.
- **AC-002** prd.md §5.2: Given `uơ`, when another letter follows, then it reads `ươ`: `dduowcj` → `được`, `nguowif` → `người`, `tuowng` → `tương`, `huowu` → `hươu`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/horn_corpus.rs` › `ac_001_w_reaches_the_vowel_group` | `cargo test --manifest-path rust/engine/Cargo.toml --test horn_corpus ac_001` |
| AC-002 | `rust/engine/tests/horn_corpus.rs` › `ac_002_uo_with_a_following_letter` | `cargo test --manifest-path rust/engine/Cargo.toml --test horn_corpus ac_002` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Editing section describes `w` reaching the vowel group and the `uơ`/`ươ` rule
- [x] The change's record links the PRD section it implements — AC-001 and AC-002 cite prd.md §5.2
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "oiw nguoiw nguoiwf dduowcj truongw huow thuowr Nguoiwf"` prints `ơi ngươi người được trương huơ thuở Người`; `Rustkey.app` rebuilt

## Must never break

- Open `uơ` words keep it: `huow` → `huơ`, `thuowr` → `thuở`, `quow` → `quơ`.
- Spelled-out horns and existing escapes are unchanged: `dduwowcj` → `được`, `hoawcj` → `hoặc`, `aww` → `aw` (the Telex corpus).
- A vowel group with no reading for `w` keeps it as a letter: `aiw` stays `aiw`.
- Escape returns the exact keys typed.

## Out of scope

- A second `w` after a reach-back (`nguoiww`) does not undo it; the `w` becomes a letter.
- Backspacing the letter after `ươ` keeps `ươ` rather than returning to `uơ`.

## Review

No review ran: low risk, no trigger fired (no public surface, 1 source file, no UI path); every AC red then green (verify.py), and the existing Telex, auto-restore, uppercase and word-end corpora still pass. One process deviation: the code was written before its tests and set aside until the red step was recorded.
