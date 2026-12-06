# A very long word gives its memory back when it ends

## Why

**Request (verbatim):** "then working on todo items". This is the open item from code review CR2-1 of 2026-12-06-m-faster-engine-2: "The engine's rendered word and raw keys keep the size of the longest word ever typed (tens of KB after a long paste); shrink them where the word is cleared, as `Word::clear` does for its letters."

A held key or a pasted URL is one long word. Since engine speed part two, buffers are kept between words so a letter key allocates nothing, but the raw keys, the rendered word and the FFI's copies of it (what the field shows, the reply text) keep the longest word's size until Rustkey quits.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Wherever a word ends (Space or Enter, Escape, Backspace to empty, reset), the engine keeps at most 64 raw keys and 256 bytes of rendering; the FFI keeps at most 256 bytes for what the field shows, the reply text and the keys Escape gave back | Dropping the buffers at every word end | An ordinary word stays under the cap, so `shrink_to` does nothing and a letter key still allocates nothing (`engine_allocs`) |
| The FFI shrinks the reply text and the keys Escape gave back at the start of the next key | Shrinking them at the word's end | The reply to the key that ends a word can be the whole word (Space restores a non-Vietnamese word's keys), and it must stay valid until the next call |

## Acceptance criteria

- **AC-001** Given a 10,000-key word, when it ends by Space, Escape or Backspace to empty, or the engine is reset, then the engine keeps at most 64 raw keys and 256 bytes of rendering; an ordinary word keeps its buffers.
- **AC-002** Given a 10,000-key word typed through the FFI, when it ends, then the FFI keeps at most 256 bytes for what the field shows, and, from the next key on, for the reply text.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/src/buffer.rs › a_very_long_word_gives_its_memory_back_when_it_ends | `cargo test --manifest-path rust/engine/Cargo.toml --lib -- buffer::tests::a_very_long_word_gives_its_memory_back_when_it_ends buffer::tests::reset_gives_a_very_long_words_memory_back` |
| AC-002 | rust/ffi/src/lib.rs › a_very_long_word_gives_its_memory_back_when_it_ends | `cargo test --manifest-path rust/ffi/Cargo.toml --lib -- tests::a_very_long_word_gives_its_memory_back_when_it_ends` |

## Must never break

- A letter key allocates nothing with the default settings (`rust/bench/tests/engine_allocs.rs`), and a key costs about 60 ns on the M4 (`engine_speed`).
- Every word types as before.

## Out of scope

- Capitalize sentences' per-letter allocation (its own todo item).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased) and todo (the item moved to Done); the README doesn't describe memory use
- [x] The change's record links the PRD section it implements — ## Why: the todo item from code review CR2-1 of 2026-12-06-m-faster-engine-2
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: no visible behaviour changes; the unit tests type a 10,000-key word through the engine and the FFI and check the buffers' capacity
- [x] Latency measured (Constitution § IV) — `make bench` on the M4, p50 ns per key: base telex 164.0 and prose 126.1; this branch telex 129.9 to 146.5 and prose 95.5 to 112.8, the same within noise. `engine_allocs` passes. `engine_speed` passes when run alone; under a load average near 5 it fails its 85 ns bound on the base commit too

## Review

**What fired:** nothing. No path in `areas.ui` changed, no public surface changed, and risk is low, so no review ran.

**Lessons filed:** none.
