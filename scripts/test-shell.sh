#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

strategy="$(mktemp "${TMPDIR:-/tmp}/rustkey-strategy-tests.XXXXXX")"
menu="$(mktemp "${TMPDIR:-/tmp}/rustkey-menu-tests.XXXXXX")"
settings="$(mktemp "${TMPDIR:-/tmp}/rustkey-settings-tests.XXXXXX")"
modes="$(mktemp "${TMPDIR:-/tmp}/rustkey-app-mode-tests.XXXXXX")"
learned="$(mktemp "${TMPDIR:-/tmp}/rustkey-learned-tests.XXXXXX")"
watchdog="$(mktemp "${TMPDIR:-/tmp}/rustkey-watchdog-tests.XXXXXX")"
trap 'rm -f "$strategy" "$menu" "$settings" "$modes" "$learned" "$watchdog"' EXIT

swiftc -O macos/Sources/Input/InjectionStrategy.swift macos/Tests/InjectionStrategyTests.swift -o "$strategy"
"$strategy"

swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o "$watchdog"
"$watchdog"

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
  macos/Sources/App/MenuContent.swift \
  macos/Sources/App/SettingsView.swift \
  macos/Tests/SettingsWindowTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$settings"
"$settings"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Tests/AppModesTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework CoreGraphics \
  -o "$modes"
"$modes"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Tests/LearnedWordsTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$learned"
"$learned"

sh ./scripts/test-globe.sh

sh ./scripts/test-menu-icon.sh

sh ./scripts/test-signing.sh

sh ./scripts/test-universal.sh

sh ./scripts/test-release.sh
