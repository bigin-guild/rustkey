#!/bin/sh
# AC-008: the rusage sampler records footprint, CPU and wakeups for a live
# process, and refuses a pid that doesn't exist.
set -eu
cd "$(dirname "$0")/../.."

tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-sampler-test.XXXXXX")"
pid=""
trap 'rm -rf "$tmp"; [ -n "$pid" ] && kill "$pid" 2>/dev/null || true' EXIT

cc -O2 -Wall -Werror bench/sample/rusage.c -o "$tmp/rusage"

sleep 10 &
pid=$!

"$tmp/rusage" --pid "$pid" --seconds 1 --interval 0.25 > "$tmp/out.csv"

header="$(head -n 1 "$tmp/out.csv")"
[ "$header" = "t_s,phys_footprint_bytes,cpu_ms,pkg_idle_wkups,interrupt_wkups" ] || { echo "FAIL header: $header"; exit 1; }
rows="$(tail -n +2 "$tmp/out.csv" | wc -l | tr -d ' ')"
[ "$rows" -ge 3 ] || { echo "FAIL expected >= 3 samples, got $rows"; cat "$tmp/out.csv"; exit 1; }
footprint="$(sed -n 2p "$tmp/out.csv" | cut -d, -f2)"
[ "$footprint" -gt 0 ] || { echo "FAIL footprint $footprint"; exit 1; }

if "$tmp/rusage" --pid 999999 --seconds 1 --interval 0.25 > /dev/null 2> "$tmp/err"; then
  echo "FAIL a missing pid must exit non-zero"; exit 1
fi
grep -q 999999 "$tmp/err" || { echo "FAIL message must name the pid"; cat "$tmp/err"; exit 1; }

echo "sampler test: $rows samples; missing pid refused"
