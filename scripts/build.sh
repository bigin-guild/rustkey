#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

# One app for Apple Silicon and Intel: each architecture links its own slice
# of the Rust library, then lipo joins the two binaries.
triples="aarch64-apple-darwin x86_64-apple-darwin"
installed="$(rustup target list --installed)"
for triple in $triples; do
  if ! printf '%s\n' "$installed" | grep -qx "$triple"; then
    echo "error: the Rust target $triple is not installed; run: rustup target add $triple" >&2
    exit 1
  fi
done

minos="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' macos/Info.plist)"
slices="build/slices"
rm -rf "$slices"
mkdir -p "$slices"

for triple in $triples; do
  cargo build --release --locked --manifest-path rust/ffi/Cargo.toml --target "$triple"
  arch="${triple%%-*}"
  [ "$arch" = "aarch64" ] && arch="arm64"
  swiftc -O -target "$arch-apple-macos$minos" \
    -import-objc-header macos/Sources/Bridge/vietkey.h \
    macos/Sources/App/main.swift \
    macos/Sources/App/MenuBar.swift \
    macos/Sources/App/MenuContent.swift \
    macos/Sources/App/AboutNotices.swift \
    macos/Sources/App/SettingsView.swift \
    macos/Sources/System/SettingsBackup.swift \
    macos/Sources/App/StatusMark.swift \
    macos/Sources/System/SecureInputOwner.swift \
    macos/Sources/App/UpdateCheck.swift \
    macos/Sources/App/UpdateInstall.swift \
    macos/Sources/Input/EventTapManager.swift \
    macos/Sources/Input/InjectionStrategy.swift \
    macos/Sources/Input/InputRoute.swift \
    macos/Sources/Input/KeyLayout.swift \
    macos/Sources/Input/KeyProcessor.swift \
    macos/Sources/Input/TapWatchdog.swift \
    macos/Sources/Input/TextInjector.swift \
    macos/Sources/System/AppState.swift \
    macos/Sources/System/InputMethodInstall.swift \
    macos/Sources/System/ModeShortcut.swift \
    macos/Sources/System/SharedSettings.swift \
    macos/Sources/System/SingleInstance.swift \
    -L "rust/target/$triple/release" -lrustkey_ffi \
    -framework AppKit -framework ApplicationServices -framework Carbon -framework CoreGraphics -framework Security -framework SwiftUI \
    -o "$slices/Rustkey-$arch"
  swiftc -O -target "$arch-apple-macos$minos" \
    -import-objc-header macos/Sources/Bridge/vietkey.h \
    macos/InputMethod/main.swift \
    macos/InputMethod/InputController.swift \
    macos/InputMethod/InputKeyHandler.swift \
    macos/Sources/Input/InputRoute.swift \
    macos/Sources/System/SharedSettings.swift \
    macos/Sources/System/AppState.swift \
    macos/Sources/System/ModeShortcut.swift \
    -L "rust/target/$triple/release" -lrustkey_ffi \
    -framework AppKit -framework Carbon -framework InputMethodKit \
    -o "$slices/RustkeyInputMethod-$arch"
done

app="Rustkey.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp macos/Info.plist "$app/Contents/Info.plist"
cp macos/Resources/Rustkey.icns "$app/Contents/Resources/Rustkey.icns"
for badge in en vi blocked; do
    cp "macos/Assets/rustkey-badge-$badge.svg" "$app/Contents/Resources/StatusBadge-$badge.svg"
done
cp LICENSE ATTRIBUTION.md "$app/Contents/Resources/"
cp -R macos/Resources/en.lproj macos/Resources/vi.lproj "$app/Contents/Resources/"
# About opens them in TextEdit; read-only keeps a stray edit out of the sealed bundle.
chmod 444 "$app/Contents/Resources/LICENSE" "$app/Contents/Resources/ATTRIBUTION.md"
lipo -create "$slices/Rustkey-arm64" "$slices/Rustkey-x86_64" -o "$app/Contents/MacOS/Rustkey"

# The input method rides inside Rustkey.app with Rustkey's version; Rustkey copies it
# into ~/Library/Input Methods, where macOS looks for input methods.
im="$app/Contents/Library/Input Methods/RustkeyInputMethod.app"
mkdir -p "$im/Contents/MacOS" "$im/Contents/Resources"
cp macos/InputMethod/Info.plist "$im/Contents/Info.plist"
for key in CFBundleShortVersionString CFBundleVersion; do
  /usr/libexec/PlistBuddy -c "Set :$key $(/usr/libexec/PlistBuddy -c "Print :$key" macos/Info.plist)" "$im/Contents/Info.plist"
done
# The input menu wants a square icon at 16 pt, in 1x and 2x; it tints a template for light and dark.
for size in 16 32; do
  sips -s format png -z $size $size macos/Assets/rustkey-input-source.svg --out "$slices/icon-$size.png" >/dev/null
  sips -s format tiff "$slices/icon-$size.png" --out "$slices/icon-$size.tiff" >/dev/null
done
tiffutil -cathidpicheck "$slices/icon-16.tiff" "$slices/icon-32.tiff" -out "$im/Contents/Resources/icon.tiff" >/dev/null
lipo -create "$slices/RustkeyInputMethod-arm64" "$slices/RustkeyInputMethod-x86_64" -o "$im/Contents/MacOS/RustkeyInputMethod"
rm -rf "$slices"

# Inside out: the outer signature seals the inner one.
./scripts/sign.sh "$im"
./scripts/sign.sh "$app"
echo "Built $app"
