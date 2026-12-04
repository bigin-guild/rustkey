#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

dmg="${1:-Rustkey.dmg}"
profile="${RUSTKEY_NOTARY_PROFILE:-rustkey-notary}"

if [ ! -f "$dmg" ]; then
  echo "error: $dmg not found; run make dmg first" >&2
  exit 1
fi

xcrun notarytool submit "$dmg" --keychain-profile "$profile" --wait
xcrun stapler staple "$dmg"
