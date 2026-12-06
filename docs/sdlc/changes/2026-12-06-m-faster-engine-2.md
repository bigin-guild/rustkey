# A faster engine, part two: no allocation per letter key

## Why

**Request (verbatim):** "work on the open todo items next". This is the last buildable item of docs/sdlc/todo.md: "Engine speed, part two: give `Letter::keys` inline storage and render into a reused buffer in `telex.rs`, the allocations left after 2026-12-06-m-faster-engine (~100 ns per key against OpenKey's ~75)."

[2026-12-06-m-faster-engine](2026-12-06-m-faster-engine.md) cut the cost per key from about 450 ns to about 100 ns, and left the allocations inside `telex.rs` because that file was mid-change at the time. On this Mac (an M4) the speed test measures 90–105 ns per key at p50 today, and 203 of the corpora's words allocate on some letter key. The allocations come from:
- a `Vec` of keys for every letter;
- a new `String` rendered on every key;
- `String`s built to match vowel groups whenever `a`, `e`, `o`, `d` or `w` is typed;
- a new `Word`, with empty buffers, for every word.

Quality target: well under 1 ms per key, [prd.md § 1.3](../prd.md). Constitution § IV asks for a latency measurement on the key path.

## Decisions

| Decision | Chosen | Ruled out | Why |
|---|---|---|---|
| A letter's keys | A small list holding up to 4 keys inline and spilling to a `Vec` beyond that | A dependency (`smallvec`); a fixed array | Constitution § I keeps the engine on `std`. A letter takes 1–3 keys in practice, and an undone mark can give it more, so the list must still grow |
| Rendering | `Word::render_into` writes into the engine's rendered `String`, cleared and reused. `render` stays for the tests and the word end | Returning `&str` from the word | The buffer already lives in `Engine` and is lent out by `press_char` |
| Vowel-group matching | The letter run is written as UTF-8 into a 16-byte stack buffer (`Short`) and matched by the same `match` arms, in `telex.rs` and `telex/vni.rs`; a longer run matches nothing, as before | Keeping the `String`s; reusing `auto_restore`'s `with_marked`/`is_one_of` | Same answers, with no allocation. The arms carry guards (`"ua" if open`), which need a `&str`; `is_one_of` checks one table |
| A new word | `Word::clear` empties its lists and keeps their capacity, used where `Engine` started a new `Word`; a word longer than 64 letters gives its extra room back | Keeping `Word::new` per word; keeping any length | One set of buffers for the engine's life, without a held key or a pasted URL keeping megabytes until the app quits |
| The bound | 85 ns per key at p50 on the benchmark Mac, both corpora (the speed test's bound drops from 300) | Matching OpenKey's ~75 | At least a tenth under today's cost on the same machine, with room for noise. The record reports the measured result |

## Acceptance criteria

- **AC-001** Typing the Vietnamese word corpus (`bench/corpus/telex.tsv`) through the FFI costs at most 85 ns per key at p50 on the benchmark Mac (release build, 200 passes).
- **AC-002** Typing the prose corpus (`bench/corpus/prose.tsv`) through the FFI costs at most 85 ns per key at p50 on the benchmark Mac.
- **AC-003** After one warm-up pass, no letter key of either corpus allocates memory when typed through the FFI, nor the letters of a word typed after Escape, nor a tone typed after a quick consonant undo stranded one.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/bench/tests/engine_speed.rs › telex_corpus_costs_at_most_85_ns_per_key | `cargo test --release --manifest-path rust/bench/Cargo.toml --test engine_speed telex_corpus_costs_at_most_85_ns_per_key -- --test-threads=1` |
| AC-002 | rust/bench/tests/engine_speed.rs › prose_corpus_costs_at_most_85_ns_per_key | `cargo test --release --manifest-path rust/bench/Cargo.toml --test engine_speed prose_corpus_costs_at_most_85_ns_per_key -- --test-threads=1` |
| AC-003 | rust/bench/tests/engine_allocs.rs › letter_keys_allocate_nothing, letters_after_escape_or_a_stranded_tone_allocate_nothing | `cargo test --release --manifest-path rust/bench/Cargo.toml --test engine_allocs` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG, todo (done, plus two tickets); no behaviour or privacy claim changed, and `docs/benchmarks.md` keeps the Intel Mac run it shows (out of scope)
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 1.3
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — evidence: `bench/engine.sh` run by hand on the M4, three runs on a busy machine: Rustkey 65–99 ns (telex) and 64–83 ns (prose) per key at p50, OpenKey 97–212 and 86–161 in the same runs; the speed test alone, quiet: 61 ns on both corpora, down from 90–105. The engine and FFI corpora type every word as before

## Must never break

- Every word types exactly as before. The engine's and the FFI's corpora and tests (`rust/engine`, `rust/ffi`) and the macOS shell's suite pass unchanged, including Backspace, Escape, Quick Telex, quick consonants and VNI.
- No new dependency in `rust/engine` or `rust/ffi`, and no change to the public API or the C ABI (`vietkey.h`).

## Out of scope

- Allocation at the end of a word (auto-restore, abbreviations, learned words).
- Capitalize sentences: the FFI still builds a capitalized copy of a sentence's first word on each of its letters (it did before this change; todo).
- The app-level runs in `docs/benchmarks.md`.

## Review

**What fired:** Code, because the diff touches more than 5 files (four engine sources and two bench tests). Security and UI didn't: risk is low, no untrusted input, no UI. Not asked: low risk.

**Round 1.** The built-in `code-review` (high, all findings). FAIL on three bugs, all fixed test first:
- CR1-1: a stranded tone's keys were moved out with `mem::take`, so the next tone key allocated. Now drained, so `tone_keys` keeps its buffer.
- CR1-2: Escape took `raw` the same way. Now drained.
- CR1-3: `Word::clear` kept a very long word's memory for the app's life. It now shrinks past 64 letters, with a unit test.
- CR1-7: the allocation test's dedup now sorts first.
- A new test, `letters_after_escape_or_a_stranded_tone_allocate_nothing`, joins AC-003.

Accepted:
- CR1-4: the 85 ns bound is for the benchmark Mac only, as the 300 ns one was; `rust/bench` never runs in CI.
- CR1-5: `Short` stays, because the match arms carry guards (see Decisions).

Ticketed: CR1-6, Capitalize sentences still allocates per letter of a sentence's first word. It did before this change; the CHANGELOG now says "with the default settings".

**Round 2.** `sdlc:code-reviewer` (opus) PASS. Every round-1 fix is confirmed in all its instances. Key order is unchanged in `drop_stranded_tone`, `vni_tone`, `vni_clear_tone` and `vni_mark`, and `Keys` is correct across the inline and heap boundary.
- CR2-3, fixed: `Keys`'s doc comment now covers letter indices too.
- CR2-1, ticketed in todo: the rendered word and raw keys keep the longest word's size, tens of KB at most.
- CR2-2, accepted: a letter past 4 keys spills to the heap, by design.

**Verify note:** the speed tests run right after a release build once measured 138 ns while the machine was still busy compiling; rerun with the build cached, they measured 61 ns. That's noise from the build, not the code.

**Drift:** in Deviations: `tone.rs` (`tone_index` without a Vec), and the allocation test's changes, each red again at Base.

**Lessons filed:** none new.
