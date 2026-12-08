#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-input-method-bundle.XXXXXX")"
saved_app=""
if [ -e Rustkey.app ]; then
  saved_app="$tmp/Rustkey.app"
  mv Rustkey.app "$saved_app"
fi
cleanup() {
  rm -rf Rustkey.app
  if [ -n "$saved_app" ] && [ -e "$saved_app" ]; then
    mv "$saved_app" Rustkey.app || true
  fi
  rm -rf "$tmp"
}
trap cleanup EXIT

fail() {
  echo "input method bundle tests: $1" >&2
  exit 1
}

swiftc -O macos/Sources/System/InputMethodInstall.swift macos/Sources/Input/InputRoute.swift macos/Tests/InputMethodInstallTests.swift \
  -framework Carbon -o "$tmp/install-tests"
"$tmp/install-tests"

./scripts/build.sh > "$tmp/build.log" 2>&1 || fail "build failed: $(tail -20 "$tmp/build.log")"
im="Rustkey.app/Contents/Library/Input Methods/RustkeyInputMethod.app"
[ -d "$im" ] || fail "no input method inside Rustkey.app"
plist="$im/Contents/Info.plist"
value() { /usr/libexec/PlistBuddy -c "Print :$1" "$plist" 2>/dev/null || true; }
[ "$(value CFBundleIdentifier)" = "dev.rustkey.inputmethod.Rustkey" ] || fail "bundle ID is $(value CFBundleIdentifier)"
[ -n "$(value InputMethodConnectionName)" ] || fail "no connection name"
[ "$(value InputMethodServerControllerClass)" = "RustkeyInputController" ] || fail "controller class is $(value InputMethodServerControllerClass)"
[ "$(value TISIntendedLanguage)" = "vi" ] || fail "intended language is $(value TISIntendedLanguage)"
[ "$(value tsInputMethodCharacterRepertoireKey:0)" = "Latn" ] || fail "no Latin repertoire"
[ "$(value CFBundleVersion)" = "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' macos/Info.plist)" ] \
  || fail "the input method's version differs from Rustkey's"
lipo -archs "$im/Contents/MacOS/RustkeyInputMethod" | grep -q x86_64 || fail "the input method is not universal"
lipo -archs "$im/Contents/MacOS/RustkeyInputMethod" | grep -q arm64 || fail "the input method is not universal"
codesign --verify --strict "$im" || fail "the input method's signature does not verify"
codesign --verify --strict Rustkey.app || fail "Rustkey.app's signature does not verify with the input method inside"
echo "input method bundle tests: all cases pass"
