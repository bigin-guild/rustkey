#!/bin/sh
# Builds build/bench/RKBench.app, signed like Rustkey.app so its Accessibility
# grant survives a rebuild when a signing identity is installed.
set -eu
cd "$(dirname "$0")/../.."

app=build/bench/RKBench.app
mkdir -p "$app/Contents/MacOS"

swiftc -O -framework AppKit -framework Carbon \
  bench/harness/Settle.swift bench/harness/Preflight.swift bench/harness/RKBench.swift \
  -o "$app/Contents/MacOS/RKBench"

cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>dev.rustkey.bench</string>
    <key>CFBundleName</key>
    <string>RKBench</string>
    <key>CFBundleExecutable</key>
    <string>RKBench</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
</dict>
</plist>
PLIST

./scripts/sign.sh "$app"
echo "built $app"
