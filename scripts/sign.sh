#!/bin/sh
set -eu

target="${1:?usage: sign.sh <path> [app|dmg]}"
kind="${2:-app}"

identity="${RUSTKEY_SIGN_IDENTITY:-}"
if [ -n "$identity" ]; then
  case "$identity" in
    "Developer ID Application: "*|"Apple Development: "*) ;;
    *)
      resolved="$(security find-identity -v -p codesigning 2>/dev/null | awk -v want="$identity" '
        {
          if (match($0, /"[^"]*"/)) {
            name = substr($0, RSTART + 1, RLENGTH - 2)
            if ($2 == want || name == want) { print name; exit }
          }
        }')"
      if [ -n "$resolved" ]; then
        identity="$resolved"
      fi
      ;;
  esac
else
  identities="$(security find-identity -v -p codesigning 2>/dev/null || true)"
  identity="$(printf '%s\n' "$identities" | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -n 1)"
  if [ -z "$identity" ]; then
    identity="$(printf '%s\n' "$identities" | sed -n 's/.*"\(Apple Development: [^"]*\)".*/\1/p' | head -n 1)"
  fi
fi

if [ "$kind" = "dmg" ]; then
  case "$identity" in
    "Developer ID Application: "*)
      codesign --force --timestamp --sign "$identity" "$target"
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
    codesign --force --options runtime --timestamp --sign "$identity" "$target"
    ;;
  *)
    codesign --force --sign "$identity" "$target"
    ;;
esac
