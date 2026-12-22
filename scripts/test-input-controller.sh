#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./scripts/swift-sources.sh

out="$(mktemp "${TMPDIR:-/tmp}/rustkey-input-controller-tests.XXXXXX")"
trap 'rm -f "$out"' EXIT

cargo build --release --manifest-path rust/ffi/Cargo.toml
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/InputMethod/InputKeyHandler.swift \
  macos/Sources/Input/InputRoute.swift \
  $app_state_sources \
  $test_support macos/Tests/InputControllerTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework Carbon \
  -o "$out"
"$out" macos/InputMethod
