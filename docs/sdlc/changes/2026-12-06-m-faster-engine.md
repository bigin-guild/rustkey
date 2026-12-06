# A faster engine: cut Rustkey's per-key cost

## Why

**Request (verbatim):** "fix all, do your best to optimize rustkey" (after the profile of where the engine's ~450 ns per key goes).

The engine benchmark (`docs/benchmarks.md`, PR #30) puts Rustkey at about 430–510 ns per key at p50 on an M4. On a quiet machine OpenKey's engine runs at about 75–95 ns in the same run, so it was about 5× faster. Runs on a busy machine showed OpenKey at 160–180 ns, which was noise. Both are far under the 1 ms budget ([PRD §1.3](../prd.md)), but "lightweight and fast" is Rustkey's pitch. A profile of `rustkey-bench` (macOS `sample`, 6,495 samples) showed where the time goes:

| Where | Share |
|---|---|
| Word end: `auto_restore::is_english` goes through all 188 lines of `english_words.txt` with `str::lines()` on every word | ~44% |
| Word end: `is_valid_word` called up to 3 times per word, each building a `Vec<char>` and three `String`s | ~10% |
| Word end: everything else (raw keys collected, abbreviation lookup, dictionary lookups that lowercase into a new `String`) | ~20% |
| Letter keys: `Engine::press` re-renders the word | ~17% |
| FFI `process`: clones the shown word and builds `format!("{before}{ch}")` on every key to tell whether the key passed through | ~8% |

## Decisions

| Decision | Chosen | Ruled out | Why |
|---|---|---|---|
| English list lookup | The list sorted once ignoring ASCII case (a `OnceLock`, loaded with the other lists in `load_dictionary`), and binary-searched comparing case-folded bytes, with nothing allocated | A `HashSet`; keeping the scan | Same shape as the three lists beside it; no new dependency (constitution §I). |
| Syllable checks | `is_valid_word` computed once per word end; the syllable split compares `char` slices with the tables, building no `String` | Caching per word across calls | One computation per word end is enough; slices remove the allocations. |
| Passing-key test in the FFI | Compare lengths, prefix and last char of the shown word; no clone, no `format!` | — | Same answer, no allocation per key. |
| Copies per key and per word | `Engine::press_char` lends the rendered word, which the FFI copies into the shown word's reused buffer. `Engine::reset` clears the word and keeps its buffers, where the FFI used to build a new `Engine` for every word. The raw keys are copied out for the learned-word check only when there are learned words. | — | Each removes an allocation per key or per word. The two methods are additions; `press` behaves as before. |
| `telex.rs` rendering left as it is | Out of this change | Rendering into a reused buffer | `telex.rs` is mid-change on `2026-12-06-m-quick-telex` (in review); touching it would conflict. A follow-up once that lands. |
| Where the change lives | Branch `2026-12-06-m-faster-engine`, stacked on `2026-12-06-l-ime-benchmarks` (PR #30) | Branching from `main` | The bound and the before/after numbers need `rust/bench`. |
| The speed bound | 300 ns per key at p50 on the benchmark Mac (an M4), both corpora | A bound relative to OpenKey | A third under today's cost at least; `rust/bench` never runs in CI, so the machine-specific bound fails nobody else's build. The doc reports the measured number, not the bound. |

**Result** (`bench/results/2026-12-06-Mac16-10/engine.csv`, one run, M4): Rustkey 103 / 99 ns per key at p50 (telex / prose), down from 428–510; OpenKey 77 / 75 ns in the same run. Most of what is left is allocation in `telex.rs`: a `Vec` of keys for every letter, and a new `String` rendered for every key. That is the follow-up below.

## Acceptance criteria

- **AC-001** Typing the Vietnamese word corpus (`bench/corpus/telex.tsv`) through the FFI costs at most 300 ns per key at p50 on the benchmark Mac (release build, 200 passes).
- **AC-002** Typing the prose corpus (`bench/corpus/prose.tsv`) through the FFI costs at most 300 ns per key at p50 on the benchmark Mac.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/bench/tests/engine_speed.rs` › `telex_corpus_costs_at_most_300_ns_per_key` | `cargo test --release --manifest-path rust/bench/Cargo.toml --test engine_speed telex_corpus_costs_at_most_300_ns_per_key -- --test-threads=1` |
| AC-002 | `rust/bench/tests/engine_speed.rs` › `prose_corpus_costs_at_most_300_ns_per_key` | `cargo test --release --manifest-path rust/bench/Cargo.toml --test engine_speed prose_corpus_costs_at_most_300_ns_per_key -- --test-threads=1` |

## Must never break

- Every word types exactly as before: the engine's and the FFI's corpora and tests (`rust/engine`, `rust/ffi`) pass unchanged, and the English-word lookup answers the same as the old scan for every list word in any letter case (a unit test compares them).
- No new dependency in `rust/engine` or `rust/ffi` (constitution §I). The public API only gains `Engine::press_char` and `Engine::reset`; nothing existing changes signature or behaviour, and the C ABI (`vietkey.h`) is untouched.
- Memory stays within the 15 MB footprint: the sorted English list adds one `Vec` of 188 slices.

## Out of scope

- `telex.rs` allocations: each `Letter`'s `keys` `Vec`, and `render` building a new `String` on every key. These conflict with the quick-telex change in review; a follow-up after it lands (`docs/sdlc/todo.md`).
- The app-level runs in `docs/benchmarks.md` (the manual runs PR #30 leaves to the user).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — `docs/benchmarks.md` regenerated with the new engine run; no behaviour or privacy claim changed
- [x] The change's record links the PRD section it implements — [PRD §1.3](../prd.md) (quality target: < 1 ms per key)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `bench/engine.sh` run by hand: Rustkey 103 / 99 ns per key, OpenKey 77 / 75 (`bench/results/2026-12-06-Mac16-10/engine.csv`)

## Review

The code review fired on the two public methods added to `Engine`, under the Public Surface rule. It ran as `sdlc:code-reviewer` on opus, not chosen by the user (low risk). The built-in `code-review` skill wasn't used because the change lives in a separate worktree it can't target.

- **Round 1: PASS.** No high findings and no confirmed bugs. The reviewer traced every rewritten function against the old code and found the same answer for every input: non-ASCII input, duplicates under case folding, words over 24 letters, multi-byte Backspace, and every caller of `reset`.
- **Fixed anyway:**
  - CR1-1 (medium): the speed tests are skipped in a debug build and lock the global FFI state, so `cargo test` from `rust/` no longer runs them in debug or in parallel. Recorded as a test change and re-proved failing at Base.
  - CR1-2 (medium): the must-never-break line now names the two added methods.
  - CR1-3: a test for a word longer than 24 letters.
  - CR1-4: an FFI test for Backspace passing over `ê` and `đ`.
  - CR1-7 to CR1-10: comment style and a long line; the record's table moved and corrected.
  - A clippy `div_ceil` fix in the speed test, recorded as a test change.
- **Not fixed:**
  - CR1-5: the free-text commit in `machine.json` names the branch on purpose.
  - CR1-6: the speed test doesn't check output; the engine and FFI corpora do that.
- **Follow-up:** the `telex.rs` allocations (`docs/sdlc/todo.md`).
