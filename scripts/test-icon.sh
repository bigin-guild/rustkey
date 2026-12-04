#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

[ -f macos/Resources/Rustkey.icns ] || {
    echo "missing macos/Resources/Rustkey.icns"
    exit 1
}
icon=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIconFile' macos/Info.plist 2>/dev/null || true)
[ "$icon" = "Rustkey" ] || {
    echo "CFBundleIconFile is '${icon}', expected Rustkey"
    exit 1
}

make app >/dev/null
[ -f Rustkey.app/Contents/Resources/Rustkey.icns ] || {
    echo "the built bundle has no Contents/Resources/Rustkey.icns"
    exit 1
}
built=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIconFile' Rustkey.app/Contents/Info.plist)
[ "$built" = "Rustkey" ] || {
    echo "the built bundle names '${built}', expected Rustkey"
    exit 1
}
echo "app icon: present and referenced"
