---
type: runbook
title: Benchmarking on an Intel Mac (EVKey's run)
description: Run make bench and the app suite on an Intel Mac (EVKey runs natively there); first run 2026-12-06
---

# Benchmarking on an Intel Mac

**Handoff, 2026-12-06; first run done the same day (below).** The benchmark harness (#30) and the faster engine (#31) are on `main`. The engine numbers were measured on an Apple M4 (`bench/results/2026-12-06-Mac16-10/`). No app-level run has been done yet. EVKey is Intel-only: on Apple Silicon it needs Rosetta 2, and Homebrew disabled its cask on 2026-09-01 because it fails Gatekeeper. So EVKey, and with it the full app comparison, gets measured on an Intel Mac, where every app runs natively.

The method is in [`bench/README.md`](../../bench/README.md); this page covers only the steps for this machine. Rustkey's app is universal (`scripts/build.sh`), and nothing in `bench/` assumes Apple Silicon.

## Setup (once)

1. `git clone https://github.com/bigin-guild/rustkey && cd rustkey` (or `git pull` on `main`).
2. Install the Rust toolchain, Xcode command-line tools and Python 3.
3. Install the apps:
   - **Rustkey:** `make app`, then copy `Rustkey.app` to `/Applications`. Or install the DMG from Releases.
   - **OpenKey:** the latest release from its GitHub page.
   - **EVKey:** the download from evkeyvn.com. The app is `EVKeyMac.app`, and it fails Gatekeeper, so open it once with right-click → Open.
4. Build the harness: `sh bench/harness/build.sh`. This builds `build/bench/RKBench.app`.
5. In System Settings → Privacy & Security → Accessibility, allow RKBench, Rustkey, OpenKey and EVKey.

## Engine (one run)

```sh
make bench
```

This writes `build/bench/engine.csv`; the app runs below write `bench/results/<date>-<model>/`. Copy the CSV into that folder once the first app run has created it:

```sh
cp build/bench/engine.csv bench/results/<date>-<model>/engine.csv
```

Do every run on the same day, or pass the same `RESULTS=bench/results/<folder>` to every command, so they all land in one folder.

`rust/bench/tests/engine_speed.rs` has a 300 ns per key limit set for the M4. `make bench` doesn't run it; on an older Intel CPU only that test may fail. On the i9-9980HK it does: about 390 ns per key.

## Apps (five runs each)

Before each run: quit every other input app; plug in power; set the app under test to Telex, old tone style, Vietnamese mode. Rustkey, OpenKey and EVKey use the ABC (or U.S.) layout. Built-in Telex uses Vietnamese – Telex. Leave the keyboard and mouse alone for about six minutes per run.

```sh
make bench-apps APP=rustkey RUN=1     # … RUN=5
make bench-apps APP=openkey RUN=1     # … RUN=5
make bench-apps APP=builtin RUN=1     # … RUN=5
```

For EVKey, point the script at its bundle, because it's `EVKeyMac.app`. Its process is called `EVKey` (EVKey 3.3.10), which the script finds by itself; check with `pgrep -lx EVKey`:

```sh
APP_PATH=/Applications/EVKeyMac.app make bench-apps APP=evkey RUN=1   # … RUN=5
```

EVKey ships with the modern tone style on (`SModern = 1` in `defaults read com.lamquangminh.evkey`); turn it off and make sure the menu-bar icon shows V, or the probe fails.

Built-in Telex: Vietnamese – Telex may be installed but not enabled; add it under System Settings → Keyboard → Input Sources before the first run. On macOS 26 its process is `VIM_Extension`, not `VietnameseIM`; `bench/run-apps.sh` falls back to it.

**First Intel run, 2026-12-06** (`bench/results/2026-12-06-MacBookPro16-4/`, MacBookPro16,4, i9-9980HK, macOS 26.7.3). OpenKey's app was skipped on this machine; its engine is still in `engine.csv`. Built-in runs 1–5 have no process metrics (the `VIM_Extension` lookup came after them), and EVKey run 1 failed its probe on the modern tone style, so the report shows "5 of 10" and "5 of 6 runs measured" for those.

A run that fails its probe (`vieetj dduwowngf` must come out as `việt đường`) records "not measured" with the reason. Fix the app's mode or layout and use the next run number; a run number already recorded is refused.

## Report and hand back

```sh
make bench-report RESULTS=bench/results/<date>-<model>
```

This rewrites `docs/benchmarks.md` from that folder. Commit the results folder on a branch and open a PR. Then:

- `docs/benchmarks.md` covers both machines: the M4 engine numbers and the Intel app numbers.
- The landing page's speed section (`site/index.html`, `#speed`) gets the Intel numbers: replace EVKey's "On the Intel run" tag with its result (or "no standalone engine to time", since EVKey's engine can't be called alone), and turn the "being measured" line about memory, CPU and latency into the measured values, in both languages.
- Delete this handoff, or keep it as the Intel runbook.
