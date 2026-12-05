#!/bin/sh
# Notarizes Rustkey.dmg (the default) or an app bundle, then staples the ticket to it.
set -eu
cd "$(dirname "$0")/.."

target="${1:-Rustkey.dmg}"
profile="${RUSTKEY_NOTARY_PROFILE:-rustkey-notary}"

if [ -d "$target" ]; then
  # Tab completion adds a trailing slash; ditto and stapler want the bundle's own path.
  while [ "${target%/}" != "$target" ]; do
    target="${target%/}"
  done
  # notarytool takes a zip, a DMG or a package, never a bare bundle; the
  # ticket is still stapled to the app so it travels without the image.
  work="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-notarize.XXXXXX")"
  trap 'rm -rf "$work"' EXIT
  trap 'exit 130' INT TERM HUP
  zip="$work/Rustkey.zip"
  ditto -c -k --keepParent "$target" "$zip"
  xcrun notarytool submit "$zip" --keychain-profile "$profile" --wait
elif [ -f "$target" ]; then
  xcrun notarytool submit "$target" --keychain-profile "$profile" --wait
else
  echo "error: $target not found; build it first (make dmg, or make app for Rustkey.app)" >&2
  exit 1
fi
xcrun stapler staple "$target"
