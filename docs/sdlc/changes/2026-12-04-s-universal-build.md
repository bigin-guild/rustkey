# `make app` builds one app for Apple Silicon and Intel

## Why

**Request (verbatim):** "merge it and do the universal build", after "does our fix the mac intel issue when it lagging?" found that `Rustkey.app` is arm64 only and will not open on an Intel Mac.

**Proof:** `lipo -archs Rustkey.app/Contents/MacOS/Rustkey` prints `arm64`.

**Root cause:** `scripts/build.sh` builds the FFI library and the Swift app for the host only. Intel was deferred in the `ffi-event-tap` and `signing-notarization` changes; constitution "Additional constraints" and prd.md §10 ask for `x86_64` with a universal `arm64 + x86_64` build.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `build.sh` builds `rust/ffi` for `aarch64-apple-darwin` and `x86_64-apple-darwin`, compiles the Swift app once per architecture with `-target <arch>-apple-macos13.0` against that slice, and joins the two binaries with `lipo -create` | One `swiftc` call for both | `swiftc` compiles one target per call; joining the finished binaries keeps each link against its own static library |
| The deployment target comes from `LSMinimumSystemVersion` in `macos/Info.plist` (13.0) | Hard-coding it in the script | One place for the minimum macOS |
| A missing Rust target stops the build with the `rustup target add` command to run | Installing it from the script | The script must not change the toolchain on its own |
| Make the universal build before the Intel hand check (`build/intel-handoff/HANDOFF.md`) reports back | Waiting for that report | The user asked for it now; the Intel run (tests, latency, typing) stays a manual check, AC-003 |
| `make test-shell` keeps building the host library only | Building both there | The shell tests run on this Mac; a second architecture only slows them |

## Acceptance criteria

- **AC-001** prd.md §10: Given both Rust targets installed, when `make app` runs, then `Rustkey.app/Contents/MacOS/Rustkey` holds `arm64` and `x86_64` slices, each with minimum macOS 13.0, and the app's signature verifies.
- **AC-002** prd.md §10: Given the `x86_64-apple-darwin` target is not installed, when `make app` runs, then it stops before building and names `rustup target add x86_64-apple-darwin`.
- **AC-003** prd.md §10: On an Intel Mac, the universal app opens, passes the hand checks in `build/intel-handoff/HANDOFF.md` §4 and feels instant (manual).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `scripts/test-universal.sh` › universal case | `sh ./scripts/test-universal.sh` |
| AC-002 | `scripts/test-universal.sh` › missing target case | `sh ./scripts/test-universal.sh` |
| AC-003 | manual | Needs an Intel Mac; this Mac has no Rosetta to even launch the `x86_64` slice |

## Must never break

- `make app` still signs the app (Developer ID, Apple Development or ad-hoc, `scripts/test-signing.sh`).
- `make test-shell` passes.
- `make dmg` packages the app it builds, with the Developer ID and hardened-runtime checks unchanged.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Build and run names both `rustup` targets, the universal app and macOS 13
- [x] The change's record links the PRD section it implements — AC-001–AC-003 cite prd.md §10
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `make app` built `Rustkey.app`; `lipo -info` lists `x86_64 arm64`, and `codesign -dv` shows the Developer ID signature with the hardened runtime. The running copy wasn't relaunched; the `x86_64` slice waits for AC-003 on an Intel Mac

## Out of scope

- Running the `x86_64` slice or its tests on this Mac (needs Rosetta or an Intel Mac).
- A Rosetta-based CI job.

## Review

No review ran: no trigger fired.
