#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./scripts/test-lib.sh
. ./scripts/swift-sources.sh

test_tmp input-method-bundle
set_aside_app

fail() {
  echo "input method bundle tests: $1" >&2
  exit 1
}

swiftc -O macos/Sources/System/InputMethodInstall.swift macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputMethodInstallTests.swift \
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
for key in CFBundleShortVersionString CFBundleVersion; do
  [ "$(value $key)" = "$(/usr/libexec/PlistBuddy -c "Print :$key" macos/Info.plist)" ] \
    || fail "the input method's $key differs from Rustkey's"
done
[ "$(value tsInputMethodIconFileKey)" = "icon.tiff" ] || fail "the input menu icon key is $(value tsInputMethodIconFileKey)"
[ -f "$im/Contents/Resources/icon.tiff" ] && [ -s "$im/Contents/Resources/icon.tiff" ] || fail "no input menu icon"
[ "$(value TISIconIsTemplate)" = "true" ] || fail "the input menu icon is not a template"
lipo -archs "$im/Contents/MacOS/RustkeyInputMethod" | grep -q x86_64 || fail "the input method is not universal"
lipo -archs "$im/Contents/MacOS/RustkeyInputMethod" | grep -q arm64 || fail "the input method is not universal"
codesign --verify --strict "$im" || fail "the input method's signature does not verify"
codesign --verify --strict Rustkey.app || fail "Rustkey.app's signature does not verify with the input method inside"
echo "input method bundle tests: all cases pass"
