#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./scripts/test-lib.sh

test_tmp universal-tests
set_aside_app

fail() {
  echo "universal tests: $1" >&2
  exit 1
}

# missing target case: a toolchain without the Intel target stops the build.
fakes="$tmp/bin"
fake_tool "$fakes" rustup <<'SCRIPT'
echo "aarch64-apple-darwin"
SCRIPT
if PATH="$fakes:$PATH" ./scripts/build.sh > "$tmp/missing.log" 2>&1; then
  fail "missing target case: build succeeded without x86_64-apple-darwin"
fi
grep -Fq "rustup target add x86_64-apple-darwin" "$tmp/missing.log" \
  || fail "missing target case: no rustup hint in: $(cat "$tmp/missing.log")"
[ ! -e Rustkey.app ] || fail "missing target case: an app was left behind"
echo "missing target case: ok"

# locked case: every Rust build uses Cargo.lock as committed.
locked="$tmp/locked"
fake_tool "$locked" rustup <<'SCRIPT'
printf 'aarch64-apple-darwin\nx86_64-apple-darwin\n'
SCRIPT
fake_tool "$locked" cargo <<SCRIPT
echo "\$*" >> "$tmp/cargo-args"
exit 1
SCRIPT
PATH="$locked:$PATH" ./scripts/build.sh > "$tmp/locked.log" 2>&1 || true
[ -s "$tmp/cargo-args" ] || fail "locked case: build.sh never ran cargo"
if grep -v -- "--locked" "$tmp/cargo-args" > /dev/null; then
  fail "locked case: a cargo build without --locked: $(grep -v -- '--locked' "$tmp/cargo-args")"
fi
rm -rf Rustkey.app
echo "locked case: ok"

# universal case: both slices, each for macOS 13.0, and a valid signature.
./scripts/build.sh > "$tmp/build.log" 2>&1 || fail "universal case: build failed: $(tail -20 "$tmp/build.log")"
binary="Rustkey.app/Contents/MacOS/Rustkey"
archs="$(lipo -archs "$binary")"
for arch in arm64 x86_64; do
  case " $archs " in
    *" $arch "*) ;;
    *) fail "universal case: no $arch slice (archs: $archs)" ;;
  esac
  minos="$(vtool -arch "$arch" -show-build "$binary" | awk '$1 == "minos" { print $2 }')"
  [ "$minos" = "13.0" ] || fail "universal case: $arch slice has minos '$minos', want 13.0"
done
codesign --verify --strict "Rustkey.app" || fail "universal case: signature does not verify"
echo "universal case: ok"

echo "universal tests: all cases pass"
