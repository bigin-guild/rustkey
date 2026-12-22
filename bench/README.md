# How Rustkey is benchmarked

Rustkey against macOS's built-in Vietnamese Telex, EVKey and OpenKey, on one Mac, with one corpus and one method. The results are in [`docs/benchmarks.md`](../docs/benchmarks.md), generated from the raw data in `bench/results/<date>-<model>/`.

Every app runs as it ships, set to Telex and old tone style (`hòa`): spell check, macros, English restore and the rest stay at each app's defaults. The run records each app's version and settings.

## The corpus

`bench/corpus/make_corpus.py` writes three files of `keys<TAB>expected` rows, typed in standard Telex order (each mark right after its vowel, the tone key at the end of the word), the order every Telex app accepts:

- `telex.tsv`: the Vietnamese words of Rustkey's engine corpora, minus `huơ`, whose standard keys (`huow`) read as `hươ`.
- `prose.tsv`: an everyday Vietnamese passage, typed as one stream with spaces and punctuation.
- `english.tsv`: English words typed in Vietnamese mode, graded apart, since only some apps restore them.

## Engine: `make bench`

`bench/engine.sh` times each engine through its own entry point, keycode in, decision out: Rustkey's FFI (`rust/bench`, a std-only crate) and OpenKey's `vKeyHandleEvent` (`bench/openkey/driver.cpp`, compiled with `clang++ -O2` from OpenKey's source fetched at the commit pinned in `bench/openkey/fetch.sh`). Before timing, each engine must type every corpus word correctly; one that doesn't is refused, so a misconfigured engine is never timed. Then 3 warm-up passes and 200 timed passes over the corpus; each pass's time is divided by its keys, and the CSV gives the p50 and p99 of those passes (not a per-key tail). The results doc shows one run of `make bench`. Offline, or when OpenKey's engine doesn't build, OpenKey is skipped with the reason.

Rustkey is timed through `vietkey_process_char`, the call the shell makes for every key (`KeyProcessor.swift`).

Built-in Telex and EVKey have no engine to call on their own.

## Apps: `make bench-apps APP=…`

`bench/run-apps.sh` runs one app's suite once. Run it five times per app (`RUN=1` … `RUN=5`); the report shows the median with min–max.

Before each run:

1. Quit every other input app (Rustkey, EVKey, OpenKey). Two event taps on one key stream would measure each other; RKBench refuses to start otherwise.
2. Start the app under test, set to Telex and old tone style, in Vietnamese mode. For Rustkey, EVKey and OpenKey select the ABC (or U.S.) layout, since RKBench posts US keycodes; for built-in Telex select Vietnamese – Telex.
3. Give Accessibility to RKBench (`build/bench/RKBench.app`, built by `bench/harness/build.sh`), or to the terminal it runs from.
4. Plug in power, close other apps, and leave the keyboard and mouse alone for about six minutes. RKBench types into its own window. Before every key it checks that it is the frontmost app with its window key, and it stops as soon as another app or window takes focus; Esc stops it too.

A run first **probes** the app: RKBench types `vieetj dduwowngf` and needs `việt đường`. An app that ignores RKBench's posted keys, or sits in English mode, would otherwise be measured as plain typing (fast, light and wrong). On a failed probe the run records every metric as "not measured" with the reason, and measures nothing. A run's rows join `apps.csv` only when it finishes, and a run number already there is refused.

What a run measures:

| Metric | How |
|---|---|
| Size on disk | `du -sk` of the app bundle. Built-in Telex is part of macOS. |
| Idle memory, CPU, wakeups | `build/bench/rusage`, built from `bench/sample/rusage.c` (`proc_pid_rusage`, `RUSAGE_INFO_V4`) samples the app's process every second for 60 s: median `phys_footprint` (the number `footprint <pid>` prints), CPU-ms per minute, package-idle plus interrupt wakeups per minute. |
| Typing load | RKBench types `telex.tsv` and `prose.tsv` at human speed (a key every 120 ms) and burst speed (every 15 ms). CPU per 1,000 keys is read for the app's process and for RKBench, because an InputMethodKit input method like built-in Telex does part of its work inside the app being typed into. Both cover only the typing span (first key to one second after the last), not RKBench's launch or countdown: RKBench reads its own CPU time around the span, and the app's samples bracketing it are used (the sampler's clock is the same mach clock). Memory while typing is the peak `phys_footprint` at human speed. A sampled process that exits mid-run makes its values "not measured". |
| Keystroke latency | RKBench posts one key at a time at `kCGHIDEventTap`, the path a real keyboard takes through every event tap and IMK session, and timestamps every change of its text view's text, marked text included. A key's latency runs from the post to the last change of its burst (changes less than 30 ms apart chain), so an event-tap app's backspace-then-retype counts as one finished change. A key with no change within 300 ms is a timeout, counted apart and never folded into the percentiles. After each key settles RKBench waits 50 ms before the next. p50, p90, p99 and max are nearest-rank. Every post and every text change is kept in `latency.csv` and `changes.csv`, so settle can be re-run with other constants. |
| Accuracy | The typed text against the corpus, word by word, exact matches only, after aligning the two word lists (Python's `difflib`), so one dropped or extra word costs that word and not every word after it. Vietnamese words at human and at burst speed; English words are their own column. Misses are kept in each run's `misses.tsv`. |

RKBench's posts leave `eventSourceUserData` at 0: Rustkey skips events carrying its own marker, so a tagged post would never reach its engine. A capital is posted inside a Shift key press, as a keyboard sends it.

Built-in Telex runs inside the system's Vietnamese input method; when no `VietnameseIM` process is found, its own memory and CPU are "not measured: no VietnameseIM process found" (set `IME_PID` to point at it) and only the load inside RKBench is read.

`machine.json` records the Mac once and, for each app, its version, settings and the power source at its run. Its commit is the harness's, not the measured app's build.

## Report

`make bench-report RESULTS=bench/results/<run>` turns `machine.json`, `apps.csv` and `engine.csv` into `docs/benchmarks.md`. Every app has a row in every table, including where Rustkey isn't best, and a value nobody measured reads "not measured", never 0 or blank. Give several folders (`RESULTS="bench/results/<a> bench/results/<b>"`) for one section per machine; the published report is built from `2026-12-06-MacBookPro16-4` (apps and engine, Intel) and `2026-12-06-Mac16-10` (engine, Apple M4).

## Tests

```sh
cargo test --manifest-path rust/bench/Cargo.toml
sh bench/tests/test-openkey.sh
sh bench/tests/test-bench-offline.sh
sh bench/tests/test-harness-logic.sh
sh bench/tests/test-sampler.sh
python3 -m unittest bench.tests.test_report
```
