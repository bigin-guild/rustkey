# 2026-12-06-l-ime-benchmarks
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-l-ime-benchmarks.md   (this feature's record for people)
Track: L   (sized up because: several distinct parts: engine bench, OpenKey head-to-head, harness app, sampler, report; footprint: 24 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: e723949
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: e723949 tree b3aa5bbabb5466e966e35070ac016a27d045983c
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline, in this session; first task is a throwaway spike checking each app reacts to HID-level posts

## Handoff
- Rust FFI entry: vietkey_process_key(keycode, flags, secure_input) at rust/ffi/src/lib.rs:404; vietkey_init(0) = old tone style; keycodes v=9 i=34 e=14 j=38 t=17 space=49 (rust/ffi/tests/performance.rs)
- OpenKey engine API (Sources/OpenKey/engine/Engine.h): vKeyInit(); vKeyHandleEvent(event, state, data, capsStatus, otherControlKey); globals vInputType, vCheckSpelling, vUseModernOrthography, vUseMacro set by the driver
- RKBench must not set Rustkey's eventSourceUserData marker (macos/Sources/Input/EventTapManager.swift:173) or Rustkey skips its events; post at kCGHIDEventTap from a trusted, signed process (knowledge/gotchas/testing-the-event-tap.md); sign with scripts/sign.sh
- Swift logic tests compile with swiftc like scripts/test-shell.sh; python unittest module paths need bench/__init__.py and bench/tests/__init__.py
- rust/bench is its own crate (not a configured package), so CI on Linux never builds it; it must not be added to rust/engine or rust/ffi dependencies

## Tasks
1. **Spike: does each app react to RKBench's HID-level posts (throwaway, findings logged)** — AC-011
   - Files: `bench/harness/RKBench.swift`
2. **Engine benchmark crate, std-only, CSV out, check sample before timing** — AC-001 AC-003
   - Files: `rust/bench/Cargo.toml`, `rust/bench/src/main.rs`, `rust/bench/tests/engine_bench.rs`
3. **Corpus: Vietnamese rows, English rows, prose passage** — AC-002 AC-007
   - Files: `bench/corpus/telex.tsv`, `bench/corpus/english.tsv`, `bench/corpus/prose.tsv`
4. **OpenKey fetch at a pinned commit and C++ driver; offline skip** — AC-002 AC-004
   - Files: `bench/openkey/fetch.sh`, `bench/openkey/driver.cpp`, `bench/engine.sh`, `bench/tests/test-openkey.sh`, `bench/tests/test-bench-offline.sh`
5. **Harness logic: settle, percentiles, preflight, with swiftc tests** — AC-005 AC-006 AC-010
   - Files: `bench/harness/Settle.swift`, `bench/harness/Preflight.swift`, `bench/harness/SettleTests.swift`, `bench/harness/PreflightTests.swift`, `bench/tests/test-harness-logic.sh`
6. **RKBench app, rusage sampler and the guided app run** — AC-008 AC-011
   - Files: `bench/harness/RKBench.swift`, `bench/harness/build.sh`, `bench/sample/rusage.c`, `bench/tests/test-sampler.sh`, `bench/run-apps.sh`
7. **Report generator** — AC-007 AC-009
   - Files: `bench/report.py`, `bench/__init__.py`, `bench/tests/__init__.py`, `bench/tests/test_report.py`
8. **make targets, ignore rules, README, results doc and raw data** — AC-011
   - Files: `Makefile`, `.gitignore`, `README.md`, `docs/benchmarks.md`, `bench/results/`

## Public Surface
- command `make bench` — AC-001
- command `make bench-apps` — AC-011

## Test lock
- `bench/harness/PreflightTests.swift` sha256:7977705e119e99d88c0da78f9b30587caec735694174b4d560aa36d2adb87085
- `bench/harness/SettleTests.swift` sha256:a570b49955a67bcb511bc29d41e7f8d755d002fe1f3d54a165e338528df30f72
- `bench/tests/test-bench-offline.sh` sha256:9b6f1e376920fdca78bcacf9fc30ba95206b6b403418b2e1f6d9b53e3e88822c
- `bench/tests/test-openkey.sh` sha256:0c26de67cecb1acbe52c199d79b625374a1bbd79e73c2d84cc7a23f7f04c0a46
- `bench/tests/test-sampler.sh` sha256:5704642cc3c41887dc2d75992d573907bbd13b924784f36bb768ce03af2ebfb4
- `bench/tests/test_report.py` sha256:5c3b75a43f1253aa5bf56d618e71428dde6618e957ef973014c79b6286b48dad
- `rust/bench/tests/engine_bench.rs` sha256:fd352bbb0b8193def98a99bf90e3e675eed0833f4708dc6c1a2b0dd18d976a75

## Gate log
- 2026-12-06 Stage 1: pass — plan approved by the user; app settings: defaults as shipped

## Deviations
- 2026-12-06 rust/Cargo.toml, rust/Cargo.lock: rust/bench added as a workspace member so it builds with the workspace's lockfile; rust/engine and rust/ffi dependencies unchanged
- 2026-12-06 bench/corpus/make_corpus.py: generates the three corpora in standard Telex key order (the engine corpora also hold Rustkey-only orders); huơ left out because standard huow reads as hươ
- 2026-12-06 bench/sample/summarize.py and bench/README.md added: rusage samples to metrics and machine.json for run-apps.sh; the method doc README.md links to
- 2026-12-06 Task 1 spike folded into the manual run (AC-011): it needs EVKey and OpenKey installed and Accessibility granted by the user; RKBench exits 4 and the run records latency not-measured when an app ignores the posts. docs/benchmarks.md ships with engine numbers only; app tables read not measured until the user's runs
- 2026-12-06 rust/Cargo.toml rust/Cargo.lock What: rust/bench added as a workspace member. Why: it builds against the workspace lockfile and depends on rustkey-ffi by path. Effect: rust/engine and rust/ffi dependencies unchanged; CI's per-package commands never build it.
- 2026-12-06 bench/corpus/make_corpus.py (telex, engine_words, write, main) What: the script that writes telex.tsv, prose.tsv and english.tsv. Why: every app is typed standard Telex key order, not Rustkey-only orders; huơ is left out because standard huow reads as hươ. Effect: the corpora regenerate reproducibly; no app is graded on a feature it lacks.
- 2026-12-06 bench/sample/summarize.py (idle, load, machine, main) What: turns rusage samples into metric,value lines and writes machine.json. Why: keeps run-apps.sh plain shell. Effect: bench-only; nothing in the app or engine.
- 2026-12-06 bench/report.py (accuracy, render, main) What: module functions the report tests import. Why: test_report.py calls accuracy and render directly. Effect: bench-only.
- 2026-12-06 bench/results/2026-12-06-Mac16-10/engine.csv bench/results/2026-12-06-Mac16-10/machine.json What: the first results folder, engine numbers only. Why: task 8's bench/results/ data; the app runs need the user (AC-011). Effect: docs/benchmarks.md is generated from it; its app tables read not measured until the user's runs are added.
- 2026-12-06 rust/bench/src/main.rs What: Rustkey is timed through vietkey_process_char, not vietkey_process_key as the record says. Why: process_char is the call the shell makes for every key (KeyProcessor.swift:22). Effect: the head-to-head times what ships.
- 2026-12-06 bench/corpus/prose.tsv What: the prose passage is about 145 Vietnamese words with no English words, not about 300 words with a few English. Why: English words are graded in their own table (english.tsv), so the headline stays Vietnamese-only as the builder check decided. Effect: none on fairness.
- 2026-12-06 .gitignore What: __pycache__/ ignored. Why: the report tests leave bytecode under bench/. Effect: none.
- 2026-12-06 bench/harness/RKBench.swift What: review round 1 added a probe mode (vieetj dduwowngf must give việt đường), per-key frontmost and key-window checks, Shift key presses, CPU read over the typing span, and raw changes.csv. Why: an app ignoring posted keys would have been measured as plain typing; CPU included launch; focus loss was checked indirectly. Effect: such an app is recorded not measured with the reason.
- 2026-12-06 bench/harness/Preflight.swift What: only the ABC or U.S. layout passes for event-tap apps. Why: RKBench posts US ANSI keycodes. Effect: another layout is refused, not blamed on the IME.

## Open questions
-
