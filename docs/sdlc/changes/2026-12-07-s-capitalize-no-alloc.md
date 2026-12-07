# A sentence's first word allocates nothing per letter with Capitalize sentences on

## Why

**Request (verbatim):** "then working on todo items". This is the open item from code review of 2026-12-06-m-faster-engine-2: "With Capitalize sentences on, the FFI builds a new String on each letter of a sentence's first word (`capitalize_first`); capitalize into a reused buffer."

Engine speed part two made a letter key allocate nothing with the default settings. With Capitalize sentences on, every letter of a sentence's first word still builds a new String for the capitalized word.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The engine gains `capitalize_first_into(text, out)`, which writes into a String the caller keeps; `capitalize_first` calls it | Capitalizing in the FFI itself | Transform logic stays in the engine (Constitution § I) |
| The FFI keeps that String beside `shown` and shrinks it with `shown` where a word ends | A new buffer per key | Its capacity then matches the longest ordinary word, as the other buffers do |
| Only the letter key path changes | Backspace and Escape | They already allocate through the engine's owned `String` returns, and the bound covers letter keys only |

## Acceptance criteria

- **AC-001** Given Capitalize sentences on and a warmed-up engine, when a sentence's first word is typed after ". ", then none of its letter keys allocates, and the word still comes out capitalized.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/bench/tests/engine_allocs.rs › a_sentences_first_word_allocates_nothing | `cargo test --release --manifest-path rust/bench/Cargo.toml --test engine_allocs -- a_sentences_first_word_allocates_nothing` |

## Must never break

- A sentence's first word is capitalized as before (`rust/engine/tests/sentence.rs`, the FFI capitalize tests).
- A letter key allocates nothing with the default settings (`engine_allocs`).

## Out of scope

- Allocation on Backspace and Escape.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased) and todo (the item moved to Done); nothing a user sees changes
- [x] The change's record links the PRD section it implements — ## Why: the todo item from code review of 2026-12-06-m-faster-engine-2
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: no visible behaviour changes; the test types a sentence's first word through the FFI and checks it comes out capitalized
- [x] Latency measured (Constitution § IV) — the default path is unchanged, and Capitalize sentences only drops an allocation; `make bench` p50 telex 164.6 and prose 130.3 ns per key, as on main under the same load; `engine_speed` passes 3 of 3 runs on the branch (main failed its first run after a cold build); `engine_allocs` passes

## Review

**What fired:** nothing. No path in `areas.ui` changed, the new engine function is an addition, and risk is low, so no review ran.

**Lessons filed:** none.
