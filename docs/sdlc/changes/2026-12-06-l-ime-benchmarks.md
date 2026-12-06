# Benchmarks and evals: Rustkey against built-in Telex, EVKey and OpenKey

## Why

**Request (verbatim):** "the killer feature of rustkey is lightweight and fast so we need to do evals and benchmark to compare with other verdicts app"

Rustkey's pitch is that it is light and fast, but nothing in the repo measures it against the alternatives. `rust/ffi/tests/performance.rs` only asserts that the 1 ms budget holds (constitution §IV), and `knowledge/gotchas/menu-bar-app-memory.md` records Rustkey's own footprint once. This change builds a reproducible way to measure Rustkey and three alternatives on the same Mac, with the same corpus and the same method. It produces a results document with raw data that a reader can check and re-run. It serves the team (where Rustkey really stands, and what regresses) and later the landing page, which may only claim what this data shows (`PRODUCT.md` principle 2; PRD §1.3 sets the quality targets: < 1 ms per key, < 15 MB).

**The user's words:**
- Compare against: "macOS built-in Telex, EVKey, OpenKey".
- Measure: footprint (app size on disk, idle memory, idle CPU and wakeups), typing load (CPU and memory while typing a fixed Vietnamese corpus at human and at burst speed), end-to-end keystroke latency (p50 and p99, through a harness app), and an engine micro-benchmark (Rust engine per key, with OpenKey's C++ engine head-to-head).
- Output: "Repo + landing page": a reproducible harness, a results doc with method, machine and raw data, and a short landing-page section. The landing-page section is a second, separate change on the `site-landing-page` branch, made once real numbers exist.

## Decisions

The approaches considered for the app measurements:

| Approach | Trade-off | Verdict |
|---|---|---|
| **A. Harness app plus guided run** `[recommended]`: a small signed Swift app, `RKBench`, holds a text view and posts key events at `kCGHIDEventTap`. Scripts sample each IME's process. A person starts each app's run, because Accessibility grants and installing competitors need a human. | Real end-to-end path through each IME, including event-tap and IMK apps alike. Needs a human for about 10 minutes per app. | Chosen |
| B. System Events / AppleScript typing | Fully scripted. | Ruled out: input from System Events arrives below the HID tap, so Rustkey, EVKey and OpenKey never see it (`knowledge/gotchas/testing-the-event-tap.md`). It would measure nothing. |
| C. Hardware key injector (a microcontroller acting as a USB keyboard) | Most faithful: a real HID device. | Ruled out for now: needs hardware nobody has asked for. A HID-level post from a trusted process takes the same path through the taps. |

| Decision | Ruled out | Why |
|---|---|---|
| Engine micro-benchmark is a std-only Rust binary (`rust/bench`, its own crate depending on `rustkey-ffi` by path), timing `vietkey_process_key` with `std::time::Instant` over many iterations | `criterion` | Constitution §I: no external crate without a reason; §V: the simplest thing that measures. A separate crate keeps `rust/engine`'s and `rust/ffi`'s `[dependencies]` untouched. |
| The Rust side is timed through the FFI (`vietkey_process_key`, macOS keycodes in), the same entry the shell calls | Timing `Engine` directly | OpenKey's `vKeyHandleEvent` also takes macOS keycodes. Both then do the same job: keycode in, decision out. |
| OpenKey's engine (`Sources/OpenKey/engine/*.cpp`, GPL-3.0, github.com/tuyenvm/OpenKey) is fetched at a pinned commit into `build/openkey/` (git-ignored) by `bench/openkey/fetch.sh`, and compiled with `clang++ -O2` together with a small driver `bench/openkey/driver.cpp` | Vendoring OpenKey's source into the repo | Same licence (GPL-3.0), but a copy would rot and inflate the repo. A pinned commit makes it reproducible. The fetch is a developer step, never part of `Rustkey.app` (constitution §III binds the app). |
| Both engines must produce the expected words for a check sample before they are timed; a failed check refuses to time | Timing whatever the engine does | A benchmark of a misconfigured engine (wrong input type, spelling check off) would be meaningless. |
| Latency = **key-to-settled**: from the moment RKBench posts a key-down (`mach_absolute_time`) to the last change of the text view's visible text (committed text plus marked text), where "settled" means no further change for 30 ms. A key with no change within 300 ms is recorded as a timeout, never dropped. Reported as p50, p90, p99 and max per IME. | Time to the first change | An event-tap IME replaces a word by backspaces then retyping, so the first change is a half-done state. Marked text counts as visible, which treats built-in Telex's IMK path fairly. The 30 ms quiet window is subtracted (we keep the timestamp of the last change, not the end of the wait). |
| An **accuracy eval** comes free from the same run: the text at each word end is compared with the corpus's expected word, giving words-correct % per IME | No correctness data | The user asked for "evals". A fast IME that drops or garbles keys must show it, and the data is already in hand. |
| Corpus: `bench/corpus/telex.tsv`, rows of `keys<TAB>expected`. It holds the engine's Telex corpus rows plus a fixed passage of everyday Vietnamese prose with a few English words (about 300 words). Telex only, old tone style (`hòa`), the defaults Rustkey ships. | VNI, or each app's own defaults | One input method keeps the comparison simple. Each app's settings are set to Telex and old style by hand, and the run records the settings used. |
| Each app is run **one at a time**. RKBench's preflight refuses to start when more than one known IME process (Rustkey, EVKey, OpenKey) is running, or when the selected input source doesn't match the app under test (ABC for event-tap apps, Vietnamese Telex for built-in) | Running with others alive | Two event taps on one key stream would measure each other. |
| Footprint and load come from `proc_pid_rusage` (`RUSAGE_INFO_V4`: `ri_phys_footprint`, user plus system CPU time, `ri_pkg_idle_wkups` and `ri_interrupt_wkups`), read by a small C tool `bench/sample/rusage.c`. It samples every 1 s for the idle window (60 s), and before and after each typing run. CPU is reported as CPU-ms per 1,000 keys. | `ps %cpu` or `top` | `ps` reports a decaying average, and `footprint` is slow to call in a loop. `phys_footprint` is the same number `footprint <pid>` prints (the constitution's measure). |
| For built-in Telex, part of the work happens inside the client app (IMK). Load is reported both for the IME process and for RKBench (the app being typed into), for every IME | Reporting the IME process only | Otherwise built-in Telex would look free. |
| Every app runs **as it ships**, apart from Telex and old tone style (user's choice, 2026-12-06): spell check, macros, English restore, abbreviations and smart switch stay at each app's defaults, and OpenKey's engine in the head-to-head uses OpenKey's shipped defaults. The doc records every setting. | All extras off; both setups | Measures what a user actually gets. |
| App size is the bundle's on-disk size (`du -sk`) | Download size | What sits on the Mac. Built-in Telex has no separate bundle and is reported as "part of macOS". |
| Each measurement runs 5 times. The results doc shows the median, with min–max beside it. Machine, chip, macOS version, power source, each app's version, its settings and the commit SHAs are recorded with the data. | One run | Single runs on a laptop are noise. |
| Two commands. `make bench` runs the engine micro-benchmark (Rust, plus OpenKey when its source can be fetched) with no Accessibility needed. `make bench-apps APP=<rustkey\|builtin\|evkey\|openkey>` runs the guided app suite for one app. `bench/report.py` turns `bench/results/<run>/` CSVs into `docs/benchmarks.md`. | One command that does everything | The app suite can't run unattended: it needs grants, installed apps and a hands-off Mac. |
| Results live in `bench/results/<yyyy-mm-dd>-<machine>/` (raw CSV, `machine.json`), committed. `docs/benchmarks.md` is generated from them and also committed. | Results only in the doc | Raw data lets anyone check the doc. |
| Competitor apps are installed by the user from their official sources (OpenKey 2.0.5 DMG from its GitHub release; EVKey for macOS from its official site). `docs/benchmarks.md` records versions and SHA-256 of what was measured. RKBench gets its own Accessibility grant, signed with the same `scripts/sign.sh` as the app. | Scripted installs | Installing third-party software and granting it Accessibility is the user's call and needs their hands. |
| RKBench's settle and statistics logic lives in a file with no AppKit dependency (`bench/harness/Settle.swift`), unit-tested with `swiftc` like `scripts/test-shell.sh` does | Testing it only through the GUI | Logic proven without Accessibility; only posting and observing need the real app. |

**From the builder check (my calls, marked so you can overrule them):**
- *Cadence* `[recommended]`: latency is measured **paced**. RKBench posts a key, waits for it to settle (or time out), waits 50 ms more, then posts the next key. So each key's changes are its own, and latency is reported once, not per speed. The **human** (120 ms) and **burst** (15 ms) speeds are fixed-clock runs used for CPU, memory and accuracy. At burst, keys don't settle one by one, and that is fine because no latency is read from those runs.
- *Accuracy grading* `[recommended]`: the headline accuracy, the engine check sample (AC-002, AC-003) and the latency run use **Vietnamese-only** words: the engine's telex, horn, circumflex, stroke and word-end rows plus the prose passage's Vietnamese words. Mixed-English rows (`auto_restore_cases.tsv`, `goviet_english_restore.tsv`, the prose's English words) are a separate, labelled table, "English words typed in Vietnamese mode". Abbreviation rows are left out, because they test a feature, not typing. An app without English restore loses only that table.
- *Prose passage* `[recommended]`: typed as one continuous stream with spaces and punctuation, as a person types. Accuracy diffs the final text word by word against the expected passage.
- *An app that ignores HID-level posts* `[recommended]`: the first build task is a spike, a throwaway check that each of the four apps reacts to RKBench's posted keys at all. An app that doesn't react, or that behaves differently from real typing in the spike, is reported as "not measured" with the reason. No workaround, and no hardware injector in this change. RKBench must not tag its events with Rustkey's own `eventSourceUserData` marker (`macos/Sources/Input/EventTapManager.swift:173`), or Rustkey would skip them.

**Proposals not asked for:** the accuracy eval (above). It costs nothing extra and answers "evals", but it can be dropped.

**Left to the builder:** the exact OpenKey commit to pin (latest on `master` at build time, recorded in `fetch.sh`). The 30 ms / 300 ms settle constants, which may be tuned once if real runs show a reason, recorded as a deviation. Typing speeds: human = one key every 120 ms (about 100 wpm), burst = one key every 15 ms.

## Acceptance criteria

- **AC-001** Given the engine benchmark binary and a corpus file, when it runs, then it prints CSV with the header `engine,scenario,keys,iterations,ns_per_key_p50,ns_per_key_p99`, and one `rustkey` row per scenario with positive numbers.
- **AC-002** Given OpenKey's fetched source, when the driver is built and run, then the check sample comes out as the expected Vietnamese words (`vieejt` → `việt`, `dduwowngf` → `đường`, among others), and its timing row is written as `openkey` with the same scenarios, keys and iterations as the `rustkey` rows.
- **AC-003** Given an engine whose check-sample output doesn't match the expected words, when the benchmark runs, then it times nothing for that engine, names the first mismatching word, and exits non-zero.
- **AC-004** Given OpenKey's source can't be fetched (offline, or the pinned commit is gone), when `make bench` runs, then the Rust benchmark still runs and writes its rows, and a line says OpenKey was skipped and why.
- **AC-005** Given a list of latency samples, when the statistics are computed, then p50, p90, p99 and max match nearest-rank percentiles, and timeouts are counted separately, never folded into the percentiles.
- **AC-006** Given a sequence of text-change timestamps after a posted key, when settle is computed with a 30 ms quiet window and a 300 ms timeout, then the latency is the time of the last change, not the end of the wait. No change within 300 ms is a timeout.
- **AC-007** Given the word-end texts of a run and the corpus, when accuracy is computed, then words-correct % counts exact matches only, and each wrong word is listed with what was expected.
- **AC-008** Given a running process id, when the sampler runs for a window, then it writes phys_footprint, CPU-ms and wakeup counts per sample. Given a pid that doesn't exist, it exits non-zero with a message naming the pid.
- **AC-009** Given a results folder, when `bench/report.py` runs, then `docs/benchmarks.md` has a table per metric with every app as a row, including rows where Rustkey isn't best. A metric an app wasn't measured on shows "not measured", never a zero or a blank. The machine, versions, settings and commit are listed.
- **AC-010** Given RKBench lacks Accessibility trust, or more than one known IME process is running, or the input source doesn't match the app under test, when a run starts, then it refuses, names what to fix (for missing trust, the System Settings pane), and exits non-zero without posting a key.
- **AC-011** (manual) The full suite is run on this Mac for Rustkey, built-in Telex, EVKey and OpenKey, five runs each, and the raw results and the generated `docs/benchmarks.md` are committed. An app that ignores RKBench's posted keys appears as "not measured" with the reason.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/bench/tests/engine_bench.rs` › `prints_csv_rows_for_every_scenario` | `cargo test --manifest-path rust/bench/Cargo.toml --test engine_bench prints_csv_rows_for_every_scenario` |
| AC-002 | `bench/tests/test-openkey.sh` › OpenKey check sample and matching rows | `sh bench/tests/test-openkey.sh` |
| AC-003 | `rust/bench/tests/engine_bench.rs` › `refuses_to_time_an_engine_that_fails_the_check` | `cargo test --manifest-path rust/bench/Cargo.toml --test engine_bench refuses_to_time_an_engine_that_fails_the_check` |
| AC-004 | `bench/tests/test-bench-offline.sh` › Rust rows written, OpenKey skipped with a reason | `sh bench/tests/test-bench-offline.sh` |
| AC-005 | `bench/harness/SettleTests.swift` › percentiles and timeouts | `sh bench/tests/test-harness-logic.sh` |
| AC-006 | `bench/harness/SettleTests.swift` › settle uses the last change; timeout | `sh bench/tests/test-harness-logic.sh` |
| AC-007 | `bench/tests/test_report.py` › `test_accuracy_counts_exact_matches_and_lists_misses` | `python3 -m unittest bench.tests.test_report.ReportTests.test_accuracy_counts_exact_matches_and_lists_misses` |
| AC-008 | `bench/tests/test-sampler.sh` › samples a live pid; refuses a missing pid | `sh bench/tests/test-sampler.sh` |
| AC-009 | `bench/tests/test_report.py` › `test_report_lists_every_app_and_marks_missing_metrics` | `python3 -m unittest bench.tests.test_report.ReportTests.test_report_lists_every_app_and_marks_missing_metrics` |
| AC-010 | `bench/harness/PreflightTests.swift` › refuses without trust, with two IMEs, with the wrong input source | `sh bench/tests/test-harness-logic.sh` |
| AC-011 | manual | needs Accessibility grants given by hand, two third-party apps installed by the user, and a Mac left untouched during the runs |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README "Benchmarks" section (OpenKey's fetch is a developer step; the app still opens no network), `bench/README.md` (method), `docs/benchmarks.md` (generated)
- [x] The change's record links the PRD section it implements — [PRD §1.3](../prd.md) (quality targets: < 1 ms per key, < 15 MB)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `make bench`'s script run on this Mac wrote `bench/results/2026-12-06-Mac16-10/engine.csv`; `RKBench --check-only` refused with the expected preflight messages. The app suite itself waits for the user's run (AC-011)

## Must never break

- `Rustkey.app` is unchanged: no benchmark code, harness or OpenKey source goes into the app bundle, and the app still opens no network connection (constitution §III).
- `rust/engine` and `rust/ffi` keep their `[dependencies]` as they are, and the engine's behaviour doesn't change.
- The project's regular checks (`cargo test`, clippy, check, build in `rust/engine` and `rust/ffi`, run in CI on Linux) need no Accessibility, no network, no macOS-only tool and no third-party app.
- No number goes into `docs/benchmarks.md` without its raw data in `bench/results/`, and results where Rustkey loses are reported like any other.

## Failure modes

- A noisy machine (thermal throttling, background work, battery power) skews numbers → five runs, median with min–max, and machine state recorded with the data (AC-009, AC-011).
- Two event-tap IMEs active at once measure each other → preflight refuses (AC-010).
- A competitor drops or garbles keys under burst typing → shows in accuracy (AC-007), and its timeouts are counted, not hidden (AC-005, AC-006).
- OpenKey's source can't be fetched → the Rust benchmark still runs, with the skip named (AC-004).
- A misconfigured engine in the head-to-head → the check sample refuses to time it (AC-003).
- The process being sampled exits mid-run → the sampler stops with a message naming the pid, and the partial run is marked incomplete in its CSV (AC-008).

## Out of scope

- The landing-page section: a separate change on `site-landing-page` once `docs/benchmarks.md` has real numbers.
- VNI, other tone styles and other apps (GoTiengViet, Minkey, XKey, PHTV).
- Running the app suite in CI: it needs grants and installed third-party apps.
- A hardware key injector (approach C).
- Optimizing Rustkey based on the results: any fix the numbers suggest is its own change.

## Review

Code review (sdlc:code-reviewer, opus), three rounds; security and UI reviews didn't fire (risk low, no UI paths).

- **Round 1: FAIL.** 1 high, 8 medium, 11 low. All fixed except L9 (deprecated `activate(ignoringOtherApps:)`, which fails safe) and the Settle.swift doc comments.
  - High: an app that ignores RKBench's keys would have been measured as plain typing.
  - The main fixes:
    - a reaction probe (`vieetj dduwowngf` → `việt đường`) runs before any measurement;
    - accuracy aligns typed and expected words (`difflib`) and is also graded at burst speed;
    - typing CPU covers only the typing span;
    - per-key checks that RKBench is the frontmost app and its window is key;
    - "not measured: <reason>" rows;
    - fetch.sh no longer deletes a folder it didn't make;
    - the engine table is labelled as one run, p50/p99 of passes;
    - only the ABC or U.S. layout is accepted;
    - a run's rows are recorded only when it finishes;
    - Shift key presses around capitals;
    - raw `changes.csv`.
- **Round 2: FAIL.** 1 high: the IME sampler was killed before any sample followed the typing span, so IME CPU and memory read "not measured" with a false reason. Also Ctrl-C was ignored during the idle window, medians could hide unmeasured runs, and the frontmost app was read off the main thread. All fixed.
- **Round 3: PASS.** No findings at confidence 50 or above.

**Open for the manual run (AC-011):** check by hand that the capitals in the prose's first sentence come out with each app, since Shift posted as a key-down may not reach every IME as `flagsChanged`.

**Engine result, reported as measured:** OpenKey's engine is about 2.5× faster per key than Rustkey's: p50 162–180 ns against 428–454 ns on an M4, one run. Both are far under the 1 ms budget.
