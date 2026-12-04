#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-universal-tests.XXXXXX")"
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
  echo "universal tests: $1" >&2
  exit 1
}

# missing target case: a toolchain without the Intel target stops the build.
fakes="$tmp/bin"
mkdir -p "$fakes"
cat > "$fakes/rustup" <<'SCRIPT'
#!/bin/sh
echo "aarch64-apple-darwin"
SCRIPT
chmod +x "$fakes/rustup"
if PATH="$fakes:$PATH" ./scripts/build.sh > "$tmp/missing.log" 2>&1; then
  fail "missing target case: build succeeded without x86_64-apple-darwin"
fi
grep -Fq "rustup target add x86_64-apple-darwin" "$tmp/missing.log" \
  || fail "missing target case: no rustup hint in: $(cat "$tmp/missing.log")"
[ ! -e Rustkey.app ] || fail "missing target case: an app was left behind"
echo "missing target case: ok"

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
