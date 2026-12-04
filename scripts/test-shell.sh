#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

strategy="$(mktemp "${TMPDIR:-/tmp}/rustkey-strategy-tests.XXXXXX")"
menu="$(mktemp "${TMPDIR:-/tmp}/rustkey-menu-tests.XXXXXX")"
settings="$(mktemp "${TMPDIR:-/tmp}/rustkey-settings-tests.XXXXXX")"
trap 'rm -f "$strategy" "$menu" "$settings"' EXIT

swiftc -O macos/Sources/Input/InjectionStrategy.swift macos/Tests/InjectionStrategyTests.swift -o "$strategy"
"$strategy"

cargo build --release --manifest-path rust/ffi/Cargo.toml
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/App/MenuContent.swift \
  macos/Tests/MenuTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$menu"
"$menu"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/App/SettingsView.swift \
  macos/Tests/SettingsWindowTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$settings"
"$settings"
