#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

out="$(mktemp "${TMPDIR:-/tmp}/rustkey-shared-settings-tests.XXXXXX")"
trap 'rm -f "$out"' EXIT

cargo build --release --manifest-path rust/ffi/Cargo.toml
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/SharedSettings.swift \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Tests/SharedSettingsTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$out"
"$out"
