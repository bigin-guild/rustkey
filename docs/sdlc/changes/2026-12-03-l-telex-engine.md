# Telex engine: type Vietnamese in a pure Rust core

## Why

**Request (verbatim):** the design doc at `docs/sdlc/prd.md`. This change is its roadmap's first phase, PRD §11: "Tuần 1–2 — Engine Rust + TSV tests cho Telex (chưa có UI). Chạy qua CLI nhỏ".

Vietnamese users lose keystrokes to the built-in IME's underlined composition (PRD §1.1). This change builds the pure-Rust core that decides what a keystroke shows, proven by a TSV corpus on any OS before any macOS code exists, with a small CLI to try it by hand. Later changes add VNI, auto-restore, the C FFI and the Swift shell.

**The user's words:** none asked — the design doc settles this phase's scope. Setup recorded the stack (own std-only engine), the PRD, and the Definition of Done.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Build the engine here, in pure `std` | Depending on the bamboo-core crate | The user chose own engine at setup; the constitution makes the engine dependency-free (§ I) |
| Start with the engine, before the macOS shell | Starting with the shell and a stubbed engine | PRD §11 orders the roadmap this way; every later change calls this engine |
| One `Engine` keeps the current word's raw keys and renders the word after each key | A stateless transform per key | The word buffer and ESC rollback are PRD §5.2 requirements; the shell will call this through the FFI later |
| Recompute the word from its raw keys on every key | Transform the previous rendering in place | Recomputation makes backspace and ESC exact after any modifier (PRD §6.2) |
| Tone style is a constructor parameter, old style the default | Hard-coding one style | PRD §5.2 and §7.4 make it a user setting; old (UniKey) style is the stated default |
| Vietnamese cases live in one TSV corpus, filtered by AC | Inline Rust tables | Constitution § II requires corpus rows |
| Defer §5.2's tone key before any vowel to the syllable-validation phase | Holding a leading tone key as pending until a vowel arrives | Holding it would corrupt words whose first letter is a tone key (`sach`, `star`); telling those apart needs syllable validation, which arrives with auto-restore (PRD §6.2). The engine keeps the key as a letter (`msa` for intended `má`), listed in `known_limitations.tsv`; AC-005 still proves the tone key after the vowel cluster or the final consonant |

**Bug:** not a bug.

**Proposals not asked for:** none. VNI, auto-restore, abbreviations and the shell are later phases, not dropped proposals.

## Acceptance criteria

- **AC-001** — prd.md §5.2: Given an empty engine, when the Telex keys `vieejt` are pressed, then the word renders `việt`.
- **AC-002** — prd.md §5.2: Given an empty engine, when `ddi` is pressed, then the word renders `đi`.
- **AC-003** — prd.md §5.2: Given an empty engine, when a vowel word is followed by `s`, `f`, `r`, `x` or `j`, then it renders with sắc, huyền, hỏi, ngã or nặng respectively (`mas` → `má`, `maf` → `mà`, `mar` → `mả`, `max` → `mã`, `maj` → `mạ`).
- **AC-004** — prd.md §5.2: Given a word where a Telex modifier or tone key was already applied, when the same key is pressed again, then the modification is undone (`aaa` → `aa`, `ddd` → `dd`, `ass` → `as`).
- **AC-005** — prd.md §5.2: Given an empty engine, when the tone key comes after the rest of the word, then the word still renders with its tone (`vieetj` → `việt`, `tieengs` → `tiếng`).
- **AC-006** — prd.md §5.2: Given the old tone style, when `hoaf` is typed, then it renders `hòa`; given the new tone style, it renders `hoà`; likewise `khoer` → `khỏe` / `khoẻ`.
- **AC-007** — prd.md §5.2: Given a word in progress, when Space or Enter is pressed, then the word ends and the next letter starts a new word.
- **AC-008** — prd.md §5.2: Given a word typed with Telex keys, when Escape is pressed, then the exact raw keys that were typed are returned and the word is cleared.
- **AC-009** — prd.md §5.2: Given a rendered word, when Backspace is pressed, then the word is recomputed without the last raw key (`vieejt` → `việ`).
- **AC-010** — prd.md §11: Given the CLI, when `rustkey type vieejt` runs, then it prints `việt`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/telex_corpus.rs` › `ac_001_vowel_modifiers` | `cargo test --manifest-path rust/engine/Cargo.toml --test telex_corpus ac_001` |
| AC-002 | `rust/engine/tests/telex_corpus.rs` › `ac_002_d_stroke` | `cargo test --manifest-path rust/engine/Cargo.toml --test telex_corpus ac_002` |
| AC-003 | `rust/engine/tests/telex_corpus.rs` › `ac_003_tone_keys` | `cargo test --manifest-path rust/engine/Cargo.toml --test telex_corpus ac_003` |
| AC-004 | `rust/engine/tests/telex_corpus.rs` › `ac_004_repeated_key_undoes` | `cargo test --manifest-path rust/engine/Cargo.toml --test telex_corpus ac_004` |
| AC-005 | `rust/engine/tests/telex_corpus.rs` › `ac_005_tone_after_letters` | `cargo test --manifest-path rust/engine/Cargo.toml --test telex_corpus ac_005` |
| AC-006 | `rust/engine/tests/telex_corpus.rs` › `ac_006_tone_style` | `cargo test --manifest-path rust/engine/Cargo.toml --test telex_corpus ac_006` |
| AC-007 | `rust/engine/tests/buffer.rs` › `space_and_enter_end_the_word` | `cargo test --manifest-path rust/engine/Cargo.toml --test buffer space_and_enter` |
| AC-008 | `rust/engine/tests/buffer.rs` › `escape_restores_the_raw_keys` | `cargo test --manifest-path rust/engine/Cargo.toml --test buffer escape_restores` |
| AC-009 | `rust/engine/tests/buffer.rs` › `backspace_removes_a_whole_accented_letter` | `cargo test --manifest-path rust/engine/Cargo.toml --test buffer backspace_removes_a_whole` |
| AC-010 | `rust/engine/tests/cli.rs` › `type_prints_the_telex_result` | `cargo test --manifest-path rust/engine/Cargo.toml --test cli type_prints` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — n/a: no README exists yet; this record documents the new behaviour, and no privacy claim changed
- [x] The change's record links the PRD section it implements — AC-001–AC-010 cite prd.md §5.2/§11, and Why links §11
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type vieejt` → `việt`; `rustkey type dduwowngf` → `đường`

## Must never break

- Escape returns exactly the raw keys typed for the current word, including keys that produced no visible change (PRD §5.2).
- The engine writes nothing anywhere: no log, file, clipboard or network (constitution § III).
- A word boundary clears the buffer; no text survives it (PRD §5.2).
- The engine crate keeps no dependency beyond `std` (constitution § I), and processes a key in under 1 ms on average (constitution § IV).

## Failure modes

- Untrusted input: CLI arguments and keys are arbitrary text; an unknown character passes through unchanged and nothing panics → AC-010 and the must-never-break lines.
- Very long input: an abandoned "word" of thousands of keys grows the buffer; recomputation must stay linear enough not to stall, and no input panics → the performance test in the suite.
- Concurrency, persisted data, crashes mid-write, I/O errors: none apply — the engine is a pure in-memory transform with no I/O.
- Deploy and rollback: none — nothing deploys yet.

## Out of scope

- VNI input method, syllable validation (`syllable.rs`), English auto-restore (§6), abbreviations and personal dictionaries — later roadmap phases.
- The C FFI bridge, the macOS shell, Secure Input handling, settings and code signing — later phases.
- PRD §5.2's tone key typed before any vowel (`msa` should render `má`): deferred until syllable validation exists; the key stays a letter, and `rust/engine/tests/corpus/known_limitations.tsv` records the case.
- English words that form a valid Vietnamese syllable (`test`, `list`, `text`) are not auto-restored here; they are listed in `rust/engine/tests/corpus/known_limitations.tsv` until the auto-restore phase.
- Whole-sentence undo stays off (PRD §6.3).

## Review

- **Recommended and chosen:** code, because `## Public Surface` is not none and L always runs it; chosen by the trigger list (L).
- **Verdicts:** code-reviewer r1 → `.sdlc/.work/findings/2026-12-03-l-telex-engine/code-reviewer-r1.md` → FAIL (CR-H1–H4, CR-M1–M5); r2 → `code-reviewer-r2.md` → FAIL (CR-H4); r3 → `code-reviewer-r3.md` → PASS (no high, no medium).
- **Fixed:** CR-H1 closed `oa`/`oe`/`uy` tone placement (`tone.rs`, corpus rows `hoangf`/`huynhf`); CR-H2 corpus rows for `aw`/`oo`/`uw` and their undo; CR-H3 bounded-retention unit test in `src/buffer.rs`; CR-H4 deferred by the user's scope cut, recorded in Decisions, Out of scope and `known_limitations.tsv` (`msa`); CR-M1 the long-word phase now timed on its own; CR-M2 unknown-input test; CR-M3 `khuyur` → `khuỷu` corpus row; CR-M4 `known_limitations.tsv`; CR-M5 `robustness.rs`, the performance test and the corpus locked; CR-F1 `qu` comment; AC-008's PRD citation corrected to §5.2.
- **Tickets:** CR-L1 CLI trailing/consecutive separators; CR-L2 corpus parser defaults an unknown style to Old; CR-L3 no `Default for ToneStyle`; CR-L4 CLI panics on a non-UTF-8 argument; CR-L5 retention test bounds lengths, not capacity; CR-L6 `known_limitations.tsv` rows are exercised by no test.
- **Drift and manual checks:** AC-005's keys corrected from `vietj` to `vieetj` (the former renders `viẹt`); `robustness.rs` and `known_limitations.tsv` added with no task naming them; the scope cut above; test-change deviations for `performance.rs` and the corpus TSV. No `manual` AC.
- **Lessons filed:** [Telex tone placement](../../../knowledge/gotchas/telex-tone-placement.md).
