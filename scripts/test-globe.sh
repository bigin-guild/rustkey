#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./scripts/swift-sources.sh

globe="$(mktemp "${TMPDIR:-/tmp}/rustkey-globe-tests.XXXXXX")"
chords="$(mktemp "${TMPDIR:-/tmp}/rustkey-globe-chord-tests.XXXXXX")"
clicks="$(mktemp "${TMPDIR:-/tmp}/rustkey-click-ends-word-tests.XXXXXX")"
trap 'rm -f "$globe" "$chords" "$clicks"' EXIT

swiftc -O \
  macos/Sources/System/ModeShortcut.swift \
  $test_support macos/Tests/GlobeChordTests.swift \
  -framework CoreGraphics \
  -o "$chords"
"$chords"

swiftc -O \
  macos/Sources/System/ModeShortcut.swift \
  $test_support macos/Tests/ClickEndsWordTests.swift \
  -framework CoreGraphics \
  -o "$clicks"
"$clicks"

cargo build --release --manifest-path rust/ffi/Cargo.toml
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $menu_sources \
  $test_support macos/Tests/GlobeShortcutTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework CoreGraphics \
  -o "$globe"
"$globe"
