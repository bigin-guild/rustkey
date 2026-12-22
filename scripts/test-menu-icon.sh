#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./scripts/swift-sources.sh

icon="$(mktemp "${TMPDIR:-/tmp}/rustkey-menu-icon-tests.XXXXXX")"
trap 'rm -f "$icon"' EXIT

cargo build --release --manifest-path rust/ffi/Cargo.toml
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $menu_sources \
  macos/Sources/App/StatusMark.swift \
  $test_support macos/Tests/MenuIconTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit \
  -o "$icon"
"$icon"

# The app falls back to text without a badge, so a missing one would fail silently.
make app >/dev/null
for badge in en vi blocked; do
    cmp -s "macos/Assets/rustkey-badge-$badge.svg" "Rustkey.app/Contents/Resources/StatusBadge-$badge.svg" || {
        echo "the built bundle's StatusBadge-$badge.svg is missing or differs from macos/Assets"
        exit 1
    }
done
echo "menu badges: bundled"
