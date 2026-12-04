#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

globe="$(mktemp "${TMPDIR:-/tmp}/rustkey-globe-tests.XXXXXX")"
chords="$(mktemp "${TMPDIR:-/tmp}/rustkey-globe-chord-tests.XXXXXX")"
trap 'rm -f "$globe" "$chords"' EXIT

swiftc -O \
  macos/Sources/System/ModeShortcut.swift \
  macos/Tests/GlobeChordTests.swift \
  -framework CoreGraphics \
  -o "$chords"
"$chords"

cargo build --release --manifest-path rust/ffi/Cargo.toml
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Sources/App/MenuContent.swift \
  macos/Tests/GlobeShortcutTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework CoreGraphics \
  -o "$globe"
"$globe"
