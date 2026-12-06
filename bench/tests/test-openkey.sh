#!/bin/sh
# AC-002: OpenKey's engine, fetched and built, types the check sample right and
# is timed on the same scenarios, keys and iterations as Rustkey.
set -eu
cd "$(dirname "$0")/../.."

tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-openkey-test.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

printf 'vieejt\tviệt\ndduwowngf\tđường\nawn\tăn\nhocj\thọc\ntooi\ttôi\n' > "$tmp/words.tsv"

sh bench/engine.sh --iterations 20 --corpus "$tmp/words.tsv" --out "$tmp/engine.csv"

rust="$(grep '^rustkey,words,' "$tmp/engine.csv" || true)"
open="$(grep '^openkey,words,' "$tmp/engine.csv" || true)"
[ -n "$rust" ] || { echo "FAIL no rustkey row"; cat "$tmp/engine.csv"; exit 1; }
[ -n "$open" ] || { echo "FAIL no openkey row"; cat "$tmp/engine.csv"; exit 1; }

rust_keys="$(printf '%s' "$rust" | cut -d, -f3,4)"
open_keys="$(printf '%s' "$open" | cut -d, -f3,4)"
[ "$rust_keys" = "$open_keys" ] || { echo "FAIL keys/iterations differ: rustkey $rust_keys, openkey $open_keys"; exit 1; }

echo "openkey test: check sample passes; rows match ($open_keys)"
