#!/bin/sh
# Fetches OpenKey's source (GPL-3.0, github.com/tuyenvm/OpenKey) at a pinned
# commit into a git-ignored folder, for the engine head-to-head only. Nothing
# from it goes into Rustkey.app.
set -eu
cd "$(dirname "$0")/../.."

repo="${OPENKEY_REPO:-https://github.com/tuyenvm/OpenKey.git}"
dir="${OPENKEY_DIR:-build/openkey}"
commit="${OPENKEY_COMMIT:-89c2fd3bf258562f2349f89b49d81e2f140c3fc3}"

if [ -f "$dir/.fetched-$commit" ]; then
  exit 0
fi

# Only a folder this script made (an earlier commit's marker) or an empty one
# is replaced: OPENKEY_DIR may point at someone's own clone.
if [ -d "$dir" ] && [ -n "$(ls -A "$dir")" ]; then
  if ls "$dir"/.fetched-* > /dev/null 2>&1; then
    rm -rf "$dir"
  else
    echo "cannot fetch into $dir: it holds files this script didn't put there" >&2
    exit 1
  fi
fi
mkdir -p "$dir"
git -C "$dir" init -q
if ! git -C "$dir" fetch -q --depth 1 "$repo" "$commit" 2> "$dir/.fetch-error"; then
  reason="$(tail -n 1 "$dir/.fetch-error")"
  rm -rf "$dir"
  echo "cannot fetch $repo at $commit: $reason" >&2
  exit 1
fi
git -C "$dir" -c advice.detachedHead=false checkout -q FETCH_HEAD
rm -f "$dir/.fetch-error"
touch "$dir/.fetched-$commit"
