#!/bin/sh
# Engine micro-benchmark: Rustkey's FFI and, when its source can be fetched,
# OpenKey's engine, on the same corpora and iterations. Writes one CSV.
#   sh bench/engine.sh [--iterations N] [--corpus file.tsv ...] [--out file.csv]
set -eu
cd "$(dirname "$0")/.."

iterations=200
out=build/bench/engine.csv

# Keep only the --corpus pairs in "$@", in order.
n=$#
i=0
while [ "$i" -lt "$n" ]; do
  arg=$1
  shift
  i=$((i + 1))
  [ "$i" -lt "$n" ] || { echo "bench/engine.sh: $arg needs a value" >&2; exit 1; }
  case "$arg" in
    --iterations) iterations=$1 ;;
    --out) out=$1 ;;
    --corpus) set -- "$@" --corpus "$1" ;;
    *) echo "bench/engine.sh: unknown argument $arg" >&2; exit 1 ;;
  esac
  shift
  i=$((i + 1))
done
if [ $# -eq 0 ]; then
  set -- --corpus bench/corpus/telex.tsv --corpus bench/corpus/prose.tsv
fi

mkdir -p "$(dirname "$out")" build/bench
tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-engine-bench.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

cargo build --quiet --release --manifest-path rust/Cargo.toml -p rustkey-bench
rust/target/release/rustkey-bench --iterations "$iterations" "$@" > "$tmp/engine.csv"

openkey_dir="${OPENKEY_DIR:-build/openkey}"
if OPENKEY_DIR="$openkey_dir" sh bench/openkey/fetch.sh 2> "$tmp/fetch.err"; then
  engine="$openkey_dir/Sources/OpenKey/engine"
  if clang++ -std=c++17 -O2 -w -I "$engine" \
    "$engine/Engine.cpp" "$engine/Vietnamese.cpp" "$engine/Macro.cpp" \
    "$engine/SmartSwitchKey.cpp" "$engine/ConvertTool.cpp" \
    bench/openkey/driver.cpp -o build/bench/openkey-bench 2> "$tmp/build.err"; then
    # A failed check still fails the run (it must never be timed), but the
    # Rust rows are written first.
    if ! build/bench/openkey-bench --iterations "$iterations" "$@" > "$tmp/openkey.csv"; then
      cp "$tmp/engine.csv" "$out"
      echo "OpenKey's check failed; only Rustkey's rows were written to $out" >&2
      exit 1
    fi
    tail -n +2 "$tmp/openkey.csv" >> "$tmp/engine.csv"
  else
    echo "OpenKey skipped: its engine didn't build: $(head -n 1 "$tmp/build.err")" >&2
  fi
else
  echo "OpenKey skipped: $(tail -n 1 "$tmp/fetch.err")" >&2
fi

cp "$tmp/engine.csv" "$out"
cat "$out"
