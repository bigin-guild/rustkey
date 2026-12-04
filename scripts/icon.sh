#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

out="${TMPDIR:-/tmp}/rustkey-icon"
rm -rf "$out"
mkdir -p "$out/icon.iconset" macos/Resources

master="$out/rustkey-icon.png"
sips -s format png macos/Assets/rustkey-icon.svg --out "$master" >/dev/null
[ -f "$master" ] || {
    echo "sips did not render macos/Assets/rustkey-icon.svg"
    exit 1
}

iconset="$out/icon.iconset"
sips -z 16 16 "$master" --out "$iconset/icon_16x16.png" >/dev/null
sips -z 32 32 "$master" --out "$iconset/icon_16x16@2x.png" >/dev/null
sips -z 32 32 "$master" --out "$iconset/icon_32x32.png" >/dev/null
sips -z 64 64 "$master" --out "$iconset/icon_32x32@2x.png" >/dev/null
sips -z 128 128 "$master" --out "$iconset/icon_128x128.png" >/dev/null
sips -z 256 256 "$master" --out "$iconset/icon_128x128@2x.png" >/dev/null
sips -z 256 256 "$master" --out "$iconset/icon_256x256.png" >/dev/null
sips -z 512 512 "$master" --out "$iconset/icon_256x256@2x.png" >/dev/null
sips -z 512 512 "$master" --out "$iconset/icon_512x512.png" >/dev/null
sips -z 1024 1024 "$master" --out "$iconset/icon_512x512@2x.png" >/dev/null

iconutil -c icns "$iconset" -o macos/Resources/Rustkey.icns
echo "wrote macos/Resources/Rustkey.icns"
