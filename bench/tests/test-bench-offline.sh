#!/bin/sh
# AC-004: when OpenKey's source can't be fetched, the Rust benchmark still runs
# and a line says OpenKey was skipped and why.
set -eu
cd "$(dirname "$0")/../.."

tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-offline-test.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

printf 'vieejt\tviệt\nawn\tăn\n' > "$tmp/words.tsv"

OPENKEY_REPO="file://$tmp/no-such-repo" OPENKEY_DIR="$tmp/openkey" \
  sh bench/engine.sh --iterations 5 --corpus "$tmp/words.tsv" --out "$tmp/engine.csv" 2> "$tmp/err"

grep -q '^rustkey,words,' "$tmp/engine.csv" || { echo "FAIL no rustkey row"; cat "$tmp/err"; exit 1; }
if grep -q '^openkey,' "$tmp/engine.csv"; then echo "FAIL openkey row without its source"; exit 1; fi
grep -q 'OpenKey skipped' "$tmp/err" || { echo "FAIL no skip line"; cat "$tmp/err"; exit 1; }

echo "offline test: rust rows written, OpenKey skipped with a reason"
