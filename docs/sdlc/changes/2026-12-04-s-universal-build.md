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

## Intel Mac check (AC-003)

The check ran on 2026-12-04, following `build/intel-handoff/HANDOFF.md`, against `741bb56`. The fixes it led to merged in PR #1 (https://github.com/bigin-io/rustkey/pull/1), `9e646e9`–`11c9ef6`.

```
Intel Mac model / macOS:            MacBookPro16,4 (i9-9980HK) / macOS 26.7.3
uname -m / rustc --version:         x86_64 / rustc 1.97.1
engine cargo test:                  ok (failed on 741bb56: undo_english_corpus ac_002 at 1.41 ms per word end; fixed in 7ae6754)
ffi cargo test:                     ok
clippy (engine, ffi):               clean (failed on 741bb56: manual_option_zip, new in Rust 1.97; fixed in 9e646e9)
performance tests (engine, ffi):    ok
make test-shell:                    ok, all 11 suites (failed on 741bb56: ambiguous signing identity; fixed in 29f98f6)
lipo -info:                         x86_64 arm64
Permission alert (which in front?): Rustkey's alert was in front of macOS's prompt; 504fa6e removes Rustkey's alert
Typing rows that failed (#, got):   none (26 skipped: Globe, by the owner's choice)
Lag noticed (app, words):           no
```

How the hand checks ran: keys were posted at `kCGHIDEventTap` from a process with Accessibility permission, so Rustkey's tap sees them as it sees a key press (`knowledge/gotchas/testing-the-event-tap.md`). Each result was read back from the app.

- **Rows 1–24 (TextEdit):** all pass, including the in-between states `cẻt` and `đi` before Space.
- **Row 25 (Option+Z):** English leaves `hoaf` raw; Vietnamese again gives `hòa`; the menu bar label follows.
- **Row 27 (Terminal):** Vietnamese worked, but Terminal started in Vietnamese because this Mac had already remembered Vietnamese for Terminal. A remembered choice wins over the English default, so this is expected.
- **Row 28 (password field):** with a hidden-answer dialog focused, Secure Input was on and the keys came through raw.
- **Lag:** one long Vietnamese and English sentence, typed at several speeds:
  - TextEdit and Chrome's address bar: the same output at 40 and 12 ms per key.
  - Terminal: 18 of 18 runs correct from 60 down to 15 ms per key. One run at 12 ms per key (about 80 keys a second, beyond human speed) garbled `trường đại` into `trườn dđại`.
  - VS Code (switched to Vietnamese): correct at 60, 40, 25 and 15 ms per key.
- **Not checked:** the first launch after `504fa6e`, from a reset permission.
- **Memory:** Rustkey's physical footprint was 22 MB, and the constitution §IV budget is under 10 MB. Not investigated yet.

**Verdict:** AC-003 met. The universal app opens and runs its `x86_64` half on Intel, passes the automated checks and the hand checks, and shows no lag at human typing speeds.
