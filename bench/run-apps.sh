#!/bin/sh
# One guided run of the app suite for one input app:
#   sh bench/run-apps.sh <rustkey|builtin|evkey|openkey> [run-number]
# Probes that the app types RKBench's posted keys, then measures size on disk,
# 60 s idle in the menu bar, typing load at human and burst speed, accuracy and
# paced keystroke latency, and appends the values to $RESULTS/apps.csv
# (default bench/results/<date>-<model>/). Raw samples and typed texts go to
# $RESULTS/raw/<app>/run<N>/. A value that can't be measured is recorded as
# "not measured: <reason>".
#
# Before it starts: only the app under test running, set to Telex and old tone
# style; for event-tap apps the ABC layout selected, for builtin Vietnamese –
# Telex. Then hands off the keyboard and mouse: RKBench types for ~6 minutes.
# Overrides: APP_PATH (bundle to size), IME_PID (process to sample),
# APP_VERSION, SETTINGS, RESULTS.
set -eu
cd "$(dirname "$0")/.."

app="${1:?usage: sh bench/run-apps.sh <rustkey|builtin|evkey|openkey> [run-number]}"
run="${2:-1}"
case "$app" in
  rustkey) name=Rustkey ;;
  evkey) name=EVKey ;;
  openkey) name=OpenKey ;;
  builtin) name=VietnameseIM ;;
  *) echo "unknown app $app: rustkey, builtin, evkey or openkey" >&2; exit 2 ;;
esac

model="$(sysctl -n hw.model | tr ',' '-')"
results="${RESULTS:-bench/results/$(date +%Y-%m-%d)-$model}"
raw="$results/raw/$app/run$run"
csv="$results/apps.csv"
if [ -f "$csv" ] && grep -q "^$app,[^,]*,$run," "$csv"; then
  echo "$app run $run is already in $csv: give the next run number, or delete its rows first" >&2
  exit 2
fi
mkdir -p "$raw" build/bench

rkbench=build/bench/RKBench.app/Contents/MacOS/RKBench
rusage=build/bench/rusage
[ -x "$rkbench" ] || sh bench/harness/build.sh
[ -x "$rusage" ] || cc -O2 -Wall -Werror bench/sample/rusage.c -o "$rusage"

# Rows collect beside the raw data and join apps.csv only when the run ends,
# so a stopped run leaves nothing half-recorded.
part="$raw/apps.part.csv"
: > "$part"
commit_rows() {
  [ -f "$csv" ] || echo "app,metric,run,value" > "$csv"
  cat "$part" >> "$csv"
}
record() { echo "$app,$1,$run,$2" >> "$part"; }
record_lines() { while IFS=, read -r metric value; do [ -n "$metric" ] && record "$metric" "$value"; done; }
not_measured() { reason="$1"; shift; for metric in "$@"; do record "$metric" "not measured: $reason"; done; }

IDLE="idle_footprint_mb idle_cpu_ms_per_min idle_wakeups_per_min"
IME_LOAD="typing_footprint_mb human_cpu_ms_per_1k_ime burst_cpu_ms_per_1k_ime"
ALL="size_mb $IDLE $IME_LOAD human_cpu_ms_per_1k_client burst_cpu_ms_per_1k_client
  latency_p50_ms latency_p90_ms latency_p99_ms latency_max_ms latency_timeouts
  accuracy_vi_pct accuracy_vi_burst_pct accuracy_en_pct"

ime_sampler=""
cleanup() { [ -n "$ime_sampler" ] && kill "$ime_sampler" 2>/dev/null; true; }
trap cleanup EXIT
trap 'cleanup; echo "stopped; nothing from this run was recorded" >&2; exit 130' INT TERM

"$rkbench" --target "$app" --check-only

# Version, settings and power source go into machine.json first, so even an
# app that fails the probe is listed with what was tried.
if [ "$app" = builtin ]; then
  version="${APP_VERSION:-macOS $(sw_vers -productVersion)}"
  bundle=""
else
  bundle="${APP_PATH:-/Applications/$name.app}"
  version="${APP_VERSION:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$bundle/Contents/Info.plist" 2>/dev/null || echo unknown)}"
fi
python3 bench/sample/summarize.py machine "$results/machine.json" "$app" "$version" \
  "${SETTINGS:-Telex, old tone style; everything else as shipped}"

# The probe: an app that doesn't turn `vieetj dduwowngf` into Vietnamese gets
# no numbers at all, since every other metric would be measuring plain typing.
echo "probe: hands off; RKBench types a check sample in 3 s (Esc stops)"
status=0
"$rkbench" --target "$app" --mode probe 2> "$raw/probe.err" || status=$?
if [ "$status" -ne 0 ]; then
  cat "$raw/probe.err" >&2
  if [ "$status" -eq 4 ]; then
    # shellcheck disable=SC2086
    not_measured "doesn't type RKBench's posted keys (probe failed)" $ALL
    commit_rows
    echo "recorded $app run $run as not measured" >&2
  fi
  exit "$status"
fi

# The process to sample: the app's own, or for built-in Telex the system's
# Vietnamese input method when it can be found.
ime_pid="${IME_PID:-$(pgrep -x "$name" | head -n 1 || true)}"
# On macOS 26 the built-in Vietnamese IME runs as VIM_Extension, an extension
# inside VietnameseIM.app, so there is no process named VietnameseIM.
if [ -z "$ime_pid" ] && [ "$app" = builtin ]; then
  ime_pid="$(pgrep -x VIM_Extension | head -n 1 || true)"
  if [ -n "$ime_pid" ]; then name=VIM_Extension; fi
fi

# Size on disk.
if [ "$app" = builtin ]; then
  record size_mb "part of macOS"
elif [ -d "$bundle" ]; then
  record size_mb "$(du -sk "$bundle" | awk '{printf "%.1f", $1 / 1024}')"
else
  not_measured "$bundle not found" size_mb
fi

# Idle: 60 s in the menu bar, nothing typed.
if [ -n "$ime_pid" ]; then
  echo "idle: sampling $name (pid $ime_pid) for 60 s; leave the Mac alone"
  "$rusage" --pid "$ime_pid" --seconds 60 --interval 1 > "$raw/idle.csv" || [ "$?" -eq 3 ]
  python3 bench/sample/summarize.py idle "$raw/idle.csv" | record_lines
else
  # shellcheck disable=SC2086
  not_measured "no $name process found" $IDLE $IME_LOAD
fi

# Typing load at one speed: RKBench types and reads its own CPU over the
# typing span; the IME's process is sampled alongside.
typing_run() {
  mode="$1"; shift
  out="$raw/$mode"
  mkdir -p "$out"
  ime_csv=-
  if [ -n "$ime_pid" ]; then
    ime_csv="$out/ime.csv"
    "$rusage" --pid "$ime_pid" --seconds 3600 --interval 0.5 > "$ime_csv" &
    ime_sampler=$!
  fi
  status=0
  "$rkbench" --target "$app" --mode "$mode" "$@" --out "$out" > "$out/summary.csv" || status=$?
  if [ -n "$ime_sampler" ]; then
    # Let the sampler (every 0.5 s) take at least one sample after RKBench's
    # span ends, so the span is bracketed on both sides.
    sleep 1.2
    kill "$ime_sampler" 2>/dev/null || true
    wait "$ime_sampler" 2>/dev/null || true
    ime_sampler=""
  fi
  if [ "$status" -ne 0 ]; then
    echo "RKBench $mode run ended with status $status; see the message above" >&2
    exit "$status"
  fi
  python3 bench/sample/summarize.py load "$mode" "$out/summary.csv" "$ime_csv" | record_lines
}

grade() {
  python3 bench/report.py accuracy "$1/$2-expected.txt" "$1/$2-typed.txt" 2> "$1/misses.tsv"
}

echo "typing: hands off; RKBench takes the keyboard in 3 s (Esc stops)"
typing_run human --corpus bench/corpus/telex.tsv --corpus bench/corpus/prose.tsv
record accuracy_vi_pct "$(grade "$raw/human" human)"
typing_run burst --corpus bench/corpus/telex.tsv --corpus bench/corpus/prose.tsv
record accuracy_vi_burst_pct "$(grade "$raw/burst" burst)"

mkdir -p "$raw/english"
"$rkbench" --target "$app" --mode human --corpus bench/corpus/english.tsv --out "$raw/english" > "$raw/english/summary.csv"
record accuracy_en_pct "$(grade "$raw/english" human)"

# Latency: paced, one key at a time.
mkdir -p "$raw/latency"
status=0
"$rkbench" --target "$app" --mode latency --corpus bench/corpus/telex.tsv --corpus bench/corpus/prose.tsv \
  --out "$raw/latency" > "$raw/latency/summary.csv" 2> "$raw/latency/error.txt" || status=$?
if [ "$status" -eq 0 ]; then
  grep '^latency_' "$raw/latency/summary.csv" | record_lines
elif [ "$status" -eq 4 ]; then
  cat "$raw/latency/error.txt" >&2
  not_measured "most keys changed nothing within 300 ms" latency_p50_ms latency_p90_ms latency_p99_ms latency_max_ms latency_timeouts
else
  cat "$raw/latency/error.txt" >&2
  exit "$status"
fi

commit_rows
echo "done: $app run $run → $csv"
