# The FFI unit tests share one lock

## Why

**Request (verbatim):** "fix all items, except 7 as accepted" — found while shipping the stapling change: CI failed in `rust/ffi` unit tests that change didn't touch (run 47464037323).

**Proof:** the FFI unit-test binary run 300 times on main failed 31 times, with `a_panic_passes_the_key_through_and_drops_the_word` and `a_passing_key_after_escape_drops_the_restored_word` each seeing the other's word.

**Root cause:** both tests drive the process-wide `STATE`, but `rust/ffi/src/panic_guard_tests.rs` (added in #10) declares its own `TEST_LOCK` instead of taking the one in `lib.rs`'s `tests` module, so the test runner's threads run them at the same time.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `panic_guard_tests` takes `lib.rs`'s `tests::lock()` | `--test-threads=1` in CI; a second lock per file | One lock for one shared state; CI and a local `cargo test` behave the same |

## Acceptance criteria

- **AC-001** Given the FFI unit tests, when they run 200 times in a row with the default parallel runner, then every run passes.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | scripts/test-ffi-unit-repeat.sh › repeated runs all pass | `sh scripts/test-ffi-unit-repeat.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — n/a: test-only change
- [x] The change's record links the PRD section it implements — n/a: no product behaviour; it keeps the test suite for [prd.md §5](../prd.md#5-engine-rust--thiết-kế-chi-tiết) reliable
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: nothing user-visible; 300 runs on main failed 31 times, 200 after the fix all pass

## Must never break

- Both tests still check what they checked: a panic passes the key and drops the word; a passing key after Escape drops the restored word.

## Out of scope

- The FFI integration tests in `rust/ffi/tests/`: each file is its own process with its own lock.

## Review

No review ran: no trigger fired.
