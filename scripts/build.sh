#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

cargo build --release --manifest-path rust/ffi/Cargo.toml

app="Rustkey.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp macos/Info.plist "$app/Contents/Info.plist"
cp macos/Resources/Rustkey.icns "$app/Contents/Resources/Rustkey.icns"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/App/main.swift \
  macos/Sources/Input/EventTapManager.swift \
  macos/Sources/Input/InjectionStrategy.swift \
  macos/Sources/Input/KeyProcessor.swift \
  macos/Sources/Input/TextInjector.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework ApplicationServices -framework Carbon -framework CoreGraphics \
  -o "$app/Contents/MacOS/Rustkey"

codesign --force --sign - "$app"
echo "Built $app"
