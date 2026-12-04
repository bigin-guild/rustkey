# Word end looks up the common English list in a sorted index

## Why

The word end of a word with a Telex undo key (`worrk`) checks the 9,917-word common English list twice. Each check re-split the embedded text and compared it line by line. On the Intel Mac check (i9-9980HK, `build/intel-handoff/HANDOFF.md`), `cargo test` in rust/engine failed: `ac_002_undo_restore_within_budget` measured 1.41 ms per word end against the 1 ms budget (prd.md §6.1, constitution §IV). It passes in release (about 0.25 ms) and on Apple Silicon, but the project's `test` command is an unoptimised build.

Request, verbatim: "rust/engine/tests/undo_english_corpus.rs ac_002_undo_restore_within_budget asserts <1 ms per word end and fails in an unoptimised `cargo test` build on an i9-9980HK (1.41 ms) while passing at ~0.25 ms in release; the budget check belongs in an optimised run like the existing performance tests." (The user then said: "fix here".)

Proof: that test, run with `cargo test --test undo_english_corpus ac_002` on this Mac, fails with `1.4106 ms per word end`. Root cause: `is_common_english` is a linear scan over `COMMON_ENGLISH.lines()` on every call, and the undo path calls it twice per word end.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Split and sort the common list once, in `load_dictionary` (an `OnceLock` like `DICTIONARY`), and look words up with `binary_search` | Moving the timed test to a release-only run, as the request first proposed | That hides a real cost on the slowest machine the budget meets. A lookup that scales well removes the cost itself |
| Keep `is_english` (188 entries) as it is | Indexing it too | It is small and not what the measurement shows |

## Acceptance criteria

- **AC-001** prd.md §6.1: on an unoptimised build on the Intel Mac, 100,000 word ends of `worrk` average under 1 ms each (the existing `ac_002_undo_restore_within_budget`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/undo_english_corpus.rs › ac_002_undo_restore_within_budget | `cargo test --manifest-path rust/engine/Cargo.toml --test undo_english_corpus ac_002` |

## Must never break

- Every undo and double-letter corpus row keeps its result (the full engine suite).
- The common-list check answers as the line-by-line scan did: every list word in any letter case is found, other words are not (`auto_restore.rs › common_english_matches_the_list`, a regression test that passes before and after, so not an AC).
- The engine stays pure `std` and loads its lists once, at engine start.

## Out of scope

- The release-mode performance tests and their 1 ms budget, unchanged.
- `is_english`'s 188-word list.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — n/a: no behaviour or privacy claim changes; word end only gets faster
- [x] The change's record links the PRD section it implements — AC-001 cites prd.md §6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type`: worrk → work, tienges → tiếng, befforr → befor, toolbarr → toolbar, different and berry kept

## Review

No review ran: no trigger fired.
