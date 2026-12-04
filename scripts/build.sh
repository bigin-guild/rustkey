#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

cargo build --release --manifest-path rust/ffi/Cargo.toml

app="Rustkey.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp macos/Info.plist "$app/Contents/Info.plist"
cp macos/Resources/Rustkey.icns "$app/Contents/Resources/Rustkey.icns"
cp macos/Assets/rustkey-rk-mark.svg "$app/Contents/Resources/StatusMark.svg"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/App/main.swift \
  macos/Sources/App/MenuBar.swift \
  macos/Sources/App/MenuContent.swift \
  macos/Sources/App/SettingsView.swift \
  macos/Sources/App/StatusMark.swift \
  macos/Sources/Input/EventTapManager.swift \
  macos/Sources/Input/InjectionStrategy.swift \
  macos/Sources/Input/KeyProcessor.swift \
  macos/Sources/Input/TapWatchdog.swift \
  macos/Sources/Input/TextInjector.swift \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework ApplicationServices -framework Carbon -framework CoreGraphics -framework SwiftUI \
  -o "$app/Contents/MacOS/Rustkey"

./scripts/sign.sh "$app"
echo "Built $app"
