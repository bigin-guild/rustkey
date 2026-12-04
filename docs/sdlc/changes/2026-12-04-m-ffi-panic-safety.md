# An engine panic passes the key through instead of killing Rustkey

## Why

**Request (verbatim):** "fix all items, except 7 as accepted" — audit items 4 and 8: catch_unwind around every extern "C" fn in rust/ffi so a panic passes the key through and resets the word, instead of aborting; explicit [profile.release] in rust/Cargo.toml (panic, lto, codegen-units, strip) and `--locked` release builds.

A Rust panic that unwinds out of an `extern "C"` function aborts the whole process. In an event tap that means Rustkey vanishes mid-typing. No reachable panic is known today, but one desync between the engine's raw keys and its letters (`buffer.rs` removes by index) would kill the app instead of costing one word. The release build also left its panic strategy, optimisation and lockfile use to defaults.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| One `guarded` helper wraps the body of every exported function; on a panic it drops the current word and returns the function's harmless value (pass-through for a key) | Wrapping only `vietkey_process_key` | The request says every extern fn; a panic in `set_mode` or `add_learned_word` would abort just the same |
| `panic = "unwind"` stated in `[profile.release]`, with `lto = true`, `codegen-units = 1`, `strip = "debuginfo"` | `panic = "abort"` | `catch_unwind` only works with unwinding; abort would undo the guard. Symbols stay (debuginfo only) so Swift still links the static library |
| No custom panic hook | A silent hook | A GUI app's stderr goes nowhere when launched from Finder or launchd, and a hook would hide test assertion messages in the FFI tests |

## Acceptance criteria

- **AC-001** Given a word in progress, when an FFI call panics, then the call returns pass-through, the word is dropped, and the next keys type normally (`a a` → `â`).
- **AC-002** Given the workspace manifest, then its release profile states `panic = "unwind"`, so the guard keeps working in the shipped build.
- **AC-003** Given `make app`, then every Rust build it runs passes `--locked`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/ffi/src/panic_guard_tests.rs › a_panic_passes_the_key_through_and_drops_the_word | `cd rust/ffi && cargo test --lib panic_guard_tests > ../target/panic-guard.log 2>&1; grep -q '1 passed' ../target/panic-guard.log` |
| AC-002 | rust/ffi/tests/release_profile.rs › release_profile_unwinds_so_the_ffi_guard_works | `cd rust/ffi && cargo test --test release_profile` |
| AC-003 | scripts/test-universal.sh › locked case | `sh scripts/test-universal.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — n/a: no documented behaviour or privacy claim changes; a key without a panic behaves as before
- [x] The change's record links the PRD section it implements — [prd.md §10 Build, ký code và phân phối](../prd.md#10-build-ký-code-và-phân-phối) and §8 (the tap must never leave the keyboard dead)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: nothing visible changes without a panic; `sh scripts/test-universal.sh` built and signed the universal app with the new profile and `--locked`

## Must never break

- A key handled without a panic behaves exactly as before (the whole FFI suite).
- The 1 ms key-decision budget (`rust/ffi/tests/performance.rs`).
- `make app` still produces a universal, signed app.

## Out of scope

- A panic hook that hides panic messages (see Decisions).

## Review

No review ran: low risk, no trigger fired; every AC red then green (verify.py).
