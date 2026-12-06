#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

for data in rust/engine/data/english_words.txt rust/engine/data/abbreviations.tsv rust/engine/data/vietnamese_syllables.txt; do
    grep -q "$data" ATTRIBUTION.md || {
        echo "ATTRIBUTION.md does not say where $data comes from"
        exit 1
    }
done

make app >/dev/null
for notice in LICENSE ATTRIBUTION.md; do
    cmp -s "$notice" "Rustkey.app/Contents/Resources/$notice" || {
        echo "the built bundle's Contents/Resources/$notice is missing or differs from the repository's"
        exit 1
    }
    # Opened in TextEdit, a writable copy could be saved into the sealed bundle.
    [ ! -w "Rustkey.app/Contents/Resources/$notice" ] || {
        echo "the built bundle's Contents/Resources/$notice is writable"
        exit 1
    }
done
echo "notices: bundled and complete"
