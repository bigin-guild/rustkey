#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./scripts/swift-sources.sh

cargo build --release --manifest-path rust/ffi/Cargo.toml > /dev/null 2>&1
binary="$(mktemp "${TMPDIR:-/tmp}/rustkey-app-list-tests.XXXXXX")"
trap 'rm -f "$binary"' EXIT
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $settings_window_sources \
  $test_support macos/Tests/AppListTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$binary"
"$binary"
