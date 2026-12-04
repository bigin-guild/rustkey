#!/bin/sh
set -eu

target="${1:?usage: sign.sh <path> [app|dmg]}"
kind="${2:-app}"

# Prints "<sha1> <name>" for the first usable identity whose name starts with
# $1 (prefix) or whose name or SHA-1 equals it (exact). `find-identity -v` still
# lists revoked certificates, marked with a CSSMERR_ status after the name.
find_identity() {
  security find-identity -v -p codesigning 2>/dev/null | awk -v want="$1" -v how="$2" '
    match($0, /"[^"]*"/) {
      name = substr($0, RSTART + 1, RLENGTH - 2)
      if (substr($0, RSTART + RLENGTH) ~ /CSSMERR_/) next
      if (how == "prefix" ? index(name, want) == 1 : ($2 == want || name == want)) {
        print $2 " " name
        exit
      }
    }' || true
}

if [ -n "${RUSTKEY_SIGN_IDENTITY:-}" ]; then
  found="$(find_identity "$RUSTKEY_SIGN_IDENTITY" exact)"
else
  found="$(find_identity "Developer ID Application: " prefix)"
  [ -n "$found" ] || found="$(find_identity "Apple Development: " prefix)"
fi

# A name can match several certificates in the keychain, so codesign gets the
# SHA-1; the name only chooses the flags. An override no identity matches is
# passed through as given.
if [ -n "$found" ]; then
  sign_with="${found%% *}"
  identity="${found#* }"
else
  sign_with="${RUSTKEY_SIGN_IDENTITY:-}"
  identity="$sign_with"
fi

if [ "$kind" = "dmg" ]; then
  case "$identity" in
    "Developer ID Application: "*)
      codesign --force --timestamp --sign "$sign_with" "$target"
      ;;
    *)
      echo "error: a disk image for distribution needs a Developer ID Application identity" >&2
      exit 1
      ;;
  esac
  exit 0
fi

if [ -z "$identity" ]; then
  codesign --force --sign - "$target"
  echo "warning: no signing identity found; signed ad-hoc. Accessibility resets on rebuild and the app cannot be notarized." >&2
  exit 0
fi

case "$identity" in
  "Developer ID Application: "*)
    codesign --force --options runtime --timestamp --sign "$sign_with" "$target"
    ;;
  *)
    codesign --force --sign "$sign_with" "$target"
    ;;
esac
