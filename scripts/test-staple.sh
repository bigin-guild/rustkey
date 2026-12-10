#!/bin/sh
# Notarizing and stapling the app before it is packed into the DMG.
# Usage: test-staple.sh [notarize-app|package-staples|package-fails|package-local|package-args|release]
set -eu
cd "$(dirname "$0")/.."

only="${1:-}"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-staple-tests.XXXXXX")"
saved_app=""
built_app=0
cleanup() {
  if [ "$built_app" = "1" ]; then
    rm -rf Rustkey.app
  fi
  if [ -n "$saved_app" ] && [ -e "$saved_app" ]; then
    mv "$saved_app" Rustkey.app || true
  fi
  rm -rf "$tmp"
}
trap cleanup EXIT

fakes="$tmp/bin"
mkdir -p "$fakes"
log="$tmp/log"

cat > "$fakes/security" <<'SCRIPT'
#!/bin/sh
[ "$1" = "find-identity" ] && printf '  1) 1234567890ABCDEF1234567890ABCDEF12345678 "Developer ID Application: Test (TEAMID)"\n'
exit 0
SCRIPT
cat > "$fakes/codesign" <<'SCRIPT'
#!/bin/sh
if [ "$1" = "-dv" ] || [ "$1" = "-d" ]; then
  printf 'Authority=Developer ID Application: Test (TEAMID)\nRuntime Version=10.13.0\n'
else
  printf 'codesign %s\n' "$*" >> "$RUSTKEY_TEST_LOG"
fi
SCRIPT
cat > "$fakes/xcrun" <<'SCRIPT'
#!/bin/sh
printf '%s\n' "$*" >> "$RUSTKEY_TEST_LOG"
if [ "$1" = "notarytool" ]; then
  # The file must exist while it is submitted; a zip must hold the bundle itself.
  [ -f "$3" ] || { echo "submitted file missing: $3" >&2; exit 1; }
  case "$3" in
    *.zip) unzip -l "$3" | grep -q " Rustkey.app/$" || { echo "zip has no top-level Rustkey.app/" >&2; exit 1; } ;;
  esac
  [ "${RUSTKEY_TEST_FAIL_SUBMIT:-}" = "1" ] && exit 1
fi
if [ "$1" = "stapler" ] && [ -d "$3" ]; then
  touch "$3/Contents/test-ticket"
fi
exit 0
SCRIPT
# Records whether the app it packs carries the stapled ticket.
cat > "$fakes/hdiutil" <<'SCRIPT'
#!/bin/sh
for last; do :; done
case "$1" in
  create)
    if [ -f build/dmg/Rustkey.app/Contents/test-ticket ]; then
      echo "hdiutil packed a stapled app" >> "$RUSTKEY_TEST_LOG"
    else
      echo "hdiutil packed an unstapled app" >> "$RUSTKEY_TEST_LOG"
    fi
    [ -f build/dmg/.background/background.tiff ] || { echo "missing dmg background" >&2; exit 1; }
    : > "$last"
    ;;
  attach)
    mnt="$RUSTKEY_TEST_TMP/Volumes/Rustkey"
    mkdir -p "$mnt"
    : > "$mnt/.DS_Store"
    printf '/dev/disk99\tApple_HFS\t%s\n' "$mnt"
    ;;
  detach)
    ;;
  convert)
    : > "$last"
    ;;
esac
SCRIPT
cat > "$fakes/SetFile" <<'SCRIPT'
#!/bin/sh
[ -f "$3/.VolumeIcon.icns" ] || { echo "missing dmg volume icon" >&2; exit 1; }
exit 0
SCRIPT
cat > "$fakes/osascript" <<'SCRIPT'
#!/bin/sh
exit 0
SCRIPT
chmod +x "$fakes/security" "$fakes/codesign" "$fakes/xcrun" "$fakes/hdiutil" "$fakes/SetFile" "$fakes/osascript"

failures=0
fail() {
  printf 'FAIL %s\n' "$1"
  failures=$((failures + 1))
}
run() {
  [ -z "$only" ] || [ "$only" = "$1" ]
}
quiet() {
  env -u RUSTKEY_SIGN_IDENTITY -u RUSTKEY_NOTARY_PROFILE PATH="$fakes:$PATH" RUSTKEY_TEST_LOG="$log" RUSTKEY_TEST_TMP="$tmp" "$@"
}
# Line number of the first log line matching a fixed string, or 0.
line_of() {
  grep -nF -- "$1" "$log" | head -1 | cut -d: -f1 || true
}

if run notarize-app; then
  app="$tmp/Rustkey.app"
  mkdir -p "$app/Contents/MacOS"
  : > "$log"
  if ! quiet RUSTKEY_NOTARY_PROFILE=test-profile ./scripts/notarize.sh "$app" > "$tmp/out" 2>&1; then
    fail "notarize-app: exited non-zero: $(cat "$tmp/out")"
  fi
  submit="$(sed -n '1p' "$log")"
  case "$submit" in
    "notarytool submit "*".zip --keychain-profile test-profile --wait") ;;
    *) fail "notarize-app: the zip was not submitted with the profile: $submit" ;;
  esac
  [ "$(sed -n '2p' "$log")" = "stapler staple $app" ] || fail "notarize-app: the app was not stapled: $(sed -n '2p' "$log")"
  zip="$(printf '%s' "$submit" | sed 's/^notarytool submit \(.*\.zip\) .*/\1/')"
  [ ! -e "$zip" ] || fail "notarize-app: the zip was left behind"

  # Tab completion adds a trailing slash; it is still the bundle.
  : > "$log"
  if ! quiet ./scripts/notarize.sh "$app/" > "$tmp/out" 2>&1; then
    fail "notarize-app: a trailing slash failed: $(cat "$tmp/out")"
  fi
  grep -Fq ".zip --keychain-profile" "$log" || fail "notarize-app: a trailing-slash bundle was not zipped"
  grep -Fxq "stapler staple $app" "$log" || fail "notarize-app: a trailing-slash bundle was not stapled"

  : > "$log"
  if quiet RUSTKEY_TEST_FAIL_SUBMIT=1 ./scripts/notarize.sh "$app" > "$tmp/out" 2>&1; then
    fail "notarize-app: a failed submit succeeded"
  fi
  ! grep -Fq "stapler" "$log" || fail "notarize-app: stapled after a failed submit"
  zip="$(sed -n '1p' "$log" | sed 's/^notarytool submit \(.*\.zip\) .*/\1/')"
  [ ! -e "$zip" ] || fail "notarize-app: a failed submit left the zip behind"
fi

if run package-staples || run package-fails || run package-local || run package-args; then
  if [ -e Rustkey.app ]; then
    mv Rustkey.app "$tmp/saved-Rustkey.app"
    saved_app="$tmp/saved-Rustkey.app"
  fi
  built_app=1
fi

if run package-staples; then
  : > "$log"
  if ! quiet ./scripts/package.sh --notarize "$tmp/good.dmg" > "$tmp/out" 2>&1; then
    fail "package-staples: exited non-zero: $(tail -3 "$tmp/out")"
  fi
  [ -f "$tmp/good.dmg" ] || fail "package-staples: no DMG was made"
  grep -Fxq "stapler staple Rustkey.app" "$log" || fail "package-staples: the app was not stapled"
  grep -Fxq "hdiutil packed a stapled app" "$log" || fail "package-staples: the DMG holds an app without its ticket"
fi

if run package-fails; then
  : > "$log"
  if quiet RUSTKEY_TEST_FAIL_SUBMIT=1 ./scripts/package.sh --notarize "$tmp/failed.dmg" > "$tmp/out" 2>&1; then
    fail "package-fails: a failed submit still packaged"
  fi
  [ ! -e "$tmp/failed.dmg" ] || fail "package-fails: a DMG was made"
  ! grep -Fq "stapler" "$log" || fail "package-fails: something was stapled"
fi

if run package-local; then
  : > "$log"
  if ! quiet ./scripts/package.sh "$tmp/local.dmg" > "$tmp/out" 2>&1; then
    fail "package-local: exited non-zero: $(tail -3 "$tmp/out")"
  fi
  ! grep -Fq "notarytool" "$log" || fail "package-local: notarytool ran"
fi

if run package-args; then
  # An option the script doesn't know is refused before any build, never taken as the path.
  : > "$log"
  if quiet ./scripts/package.sh --notarise "$tmp/typo.dmg" > "$tmp/out" 2>&1; then
    fail "package-args: an unknown option was accepted"
  fi
  [ ! -e "$tmp/typo.dmg" ] && [ ! -e ./--notarise ] || fail "package-args: an unknown option made a DMG"
  grep -Fq "usage" "$tmp/out" || fail "package-args: no usage message: $(cat "$tmp/out")"
  rm -f ./--notarise
  if quiet ./scripts/package.sh "$tmp/a.dmg" "$tmp/b.dmg" > "$tmp/out" 2>&1; then
    fail "package-args: two paths were accepted"
  fi
fi

if run package-staples; then
  # The flag after the path still notarizes.
  : > "$log"
  if ! quiet ./scripts/package.sh "$tmp/after.dmg" --notarize > "$tmp/out" 2>&1; then
    fail "package-staples: --notarize after the path failed: $(tail -3 "$tmp/out")"
  fi
  grep -Fxq "hdiutil packed a stapled app" "$log" || fail "package-staples: --notarize after the path was ignored"
fi

if run release; then
  package="$(grep -n 'scripts/package.sh' scripts/release.sh | head -1)"
  notarize="$(grep -n 'scripts/notarize.sh Rustkey.dmg' scripts/release.sh | head -1 | cut -d: -f1)"
  case "$package" in
    *"package.sh --notarize Rustkey.dmg"*) ;;
    *) fail "release: packages without --notarize: $package" ;;
  esac
  if [ -z "$notarize" ] || [ "${package%%:*}" -gt "$notarize" ]; then
    fail "release: the DMG is not notarized after packaging"
  fi
fi

if [ "$failures" -gt 0 ]; then
  exit 1
fi
echo "staple tests: all cases pass"
