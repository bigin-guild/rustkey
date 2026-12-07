# A letter after a Backspace allocates nothing

## Why

**Request (verbatim):** "then working on todo items". The open item, from the code review run on 2026-12-07-s-capitalize-no-alloc: "After a Backspace inside a word, the next letter key allocates: the Backspace arm sets `state.shown = word`, dropping the kept buffer; clear and push into it instead, and have `engine_allocs` type a Backspace."

**Root cause:** the FFI's Backspace arm replaces `shown`, the buffer kept for what the field shows, with the engine's freshly built String, which fits the shorter word exactly. The next letter's `push_str` must then grow it.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Backspace clears `shown` and copies the word into it | Making Backspace itself allocate nothing | The engine's `press` returns an owned String; the bound covers letter keys, and a Backspace is rarer |
| `engine_allocs` counts allocations per thread | One global counter | The harness runs the other tests, and allocates, on threads of its own: with a fourth test, the global count caught them and a test failed about one run in three |

## Acceptance criteria

- **AC-001** Given a warmed-up engine, when a letter is typed after a Backspace inside a word, then the letter key allocates nothing.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/bench/tests/engine_allocs.rs › a_letter_after_backspace_allocates_nothing | `cargo test --release --manifest-path rust/bench/Cargo.toml --test engine_allocs -- a_letter_after_backspace_allocates_nothing` |

## Must never break

- Backspace inside a word shows the same word as before (`rust/ffi/tests`).
- A letter key allocates nothing with the default settings (`engine_allocs`).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased) and todo (the item moved to Done); nothing a user sees changes
- [x] The change's record links the PRD section it implements — ## Why: the todo item from the code review run on 2026-12-07-s-capitalize-no-alloc
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: no visible behaviour changes; the FFI tests check Backspace's output, and `engine_allocs` checks the letter after it
- [x] Latency measured (Constitution § IV) — the Backspace arm copies into a kept buffer instead of moving a String in; `engine_allocs` passes 10 of 10 runs, and its new test fails without the fix

## Review

**What fired:** nothing. No path in `areas.ui` changed, no public surface changed, and risk is low, so no review ran.

**Deviations:** `engine_allocs` counts allocations per thread (see Decisions).

**Lessons filed:** none.
