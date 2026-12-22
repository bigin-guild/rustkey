#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./scripts/swift-sources.sh

binary="$(mktemp "${TMPDIR:-/tmp}/rustkey-login-item-tests.XXXXXX")"
review="$(mktemp "${TMPDIR:-/tmp}/rustkey-login-item-review-tests.XXXXXX")"
trap 'rm -f "$binary" "$review"' EXIT

cargo build --release --manifest-path rust/ffi/Cargo.toml
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $app_state_sources \
  macos/Tests/Support/FakeLoginItem.swift \
  $test_support macos/Tests/LoginItemTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$binary"
"$binary"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $settings_window_sources \
  macos/Tests/Support/FakeLoginItem.swift \
  $test_support macos/Tests/LoginItemReviewTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$review"
"$review"
