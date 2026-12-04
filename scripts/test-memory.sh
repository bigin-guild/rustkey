#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

# Constitution §IV: the app's physical footprint at idle, before Settings is
# first opened, stays under 10 MB.
budget_kb=10240
settle_seconds=3
app="Rustkey.app/Contents/MacOS/Rustkey"

if [ ! -x "$app" ]; then
  echo "memory test: $app is missing; run make app first" >&2
  exit 1
fi
# Two running copies would both rewrite every key.
if pgrep -x Rustkey >/dev/null; then
  echo "memory test: quit the running Rustkey first" >&2
  exit 1
fi

pid=""
trap '[ -n "$pid" ] && kill "$pid" 2>/dev/null; true' EXIT
trap 'exit 1' INT TERM HUP
"$app" >/dev/null 2>&1 &
pid=$!
sleep "$settle_seconds"
if ! kill -0 "$pid" 2>/dev/null; then
  echo "memory test: Rustkey exited during launch" >&2
  exit 1
fi

# vmmap prints e.g. "8624K" or "21.9M"; the C locale keeps the decimal point.
kb="$(vmmap --summary "$pid" 2>/dev/null | LC_ALL=C awk '/^Physical footprint:/ {
  v = $3; unit = substr(v, length(v)); n = substr(v, 1, length(v) - 1) + 0
  if (unit == "G") n *= 1048576; else if (unit == "M") n *= 1024; else if (unit != "K") n /= 1024
  printf "%d", n; exit }')"
if [ -z "$kb" ]; then
  echo "memory test: could not read the physical footprint" >&2
  exit 1
fi

if [ "$kb" -ge "$budget_kb" ]; then
  echo "memory test: idle footprint ${kb} KB is over the ${budget_kb} KB budget" >&2
  exit 1
fi
echo "memory test: idle footprint ${kb} KB (budget ${budget_kb} KB)"
