#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

# --notarize staples the app's own ticket before it is packed: a UDZO image is
# read-only, so the app inside can't be stapled once the DMG exists.
usage() {
  echo "usage: $0 [--notarize] [path.dmg]" >&2
  exit 2
}
notarize=0
dmg=""
for arg in "$@"; do
  case "$arg" in
    --notarize) notarize=1 ;;
    -*) usage ;;
    *)
      [ -z "$dmg" ] || usage
      dmg="$arg" ;;
  esac
done
dmg="${dmg:-Rustkey.dmg}"

./scripts/build.sh

signature="$(codesign -dv --verbose=2 Rustkey.app 2>&1 || true)"
if ! printf '%s\n' "$signature" | grep -Fq "Authority=Developer ID Application"; then
  echo "error: Rustkey.app is not signed with a Developer ID Application certificate; install one (or set RUSTKEY_SIGN_IDENTITY) and rebuild before packaging for distribution" >&2
  exit 1
fi
if ! printf '%s\n' "$signature" | grep -Fq "Runtime Version="; then
  echo "error: Rustkey.app is not signed with the hardened runtime; a notarized build needs a Developer ID signature that carries it" >&2
  exit 1
fi

if [ "$notarize" = "1" ]; then
  ./scripts/notarize.sh Rustkey.app
fi

# macos/Assets/dmg-background.tiff is 660x400 pt (@1x/@2x). Its Dong Son drum
# motif is public domain: https://commons.wikimedia.org/wiki/File:Tr%E1%BB%91ng_%C4%91%E1%BB%93ng_%C4%90%C3%B4ng_S%C6%A1n.svg
tmp_dmg="build/Rustkey.dmg"
rw_dmg="build/Rustkey-rw.dmg"
mount_dir=""
done=0
cleanup() {
  if [ -n "$mount_dir" ] && [ -d "$mount_dir" ]; then
    hdiutil detach "$mount_dir" -quiet 2>/dev/null || hdiutil detach "$mount_dir" -force -quiet 2>/dev/null || true
  fi
  rm -f "$rw_dmg"
  rm -rf build/dmg
  if [ "$done" = "0" ]; then
    rm -f "$tmp_dmg"
  fi
}
trap cleanup EXIT

rm -f "$tmp_dmg" "$rw_dmg"
rm -rf build/dmg
mkdir -p build/dmg/.background
cp -R Rustkey.app build/dmg/
ln -s /Applications build/dmg/Applications
cp macos/Assets/dmg-background.tiff build/dmg/.background/background.tiff

hdiutil create -volname Rustkey -srcfolder build/dmg -ov -format UDRW -fs HFS+ "$rw_dmg"
mount_dir="$(hdiutil attach -readwrite -noverify -noautoopen "$rw_dmg" | awk -F'\t' '/\/Volumes\// {print $NF; exit}')"
[ -n "$mount_dir" ] || { echo "error: could not mount $rw_dmg" >&2; exit 1; }
vol_name="$(basename "$mount_dir")"

osascript - "$vol_name" <<'APPLESCRIPT'
on run argv
  set volName to item 1 of argv
  tell application "Finder"
    tell disk volName
      open
      set current view of container window to icon view
      set toolbar visible of container window to false
      set statusbar visible of container window to false
      set bounds of container window to {120, 120, 780, 548}
      set viewOptions to the icon view options of container window
      set arrangement of viewOptions to not arranged
      set icon size of viewOptions to 128
      set text size of viewOptions to 12
      set background picture of viewOptions to file ".background:background.tiff"
      set position of item "Rustkey.app" of container window to {180, 176}
      set position of item "Applications" of container window to {480, 176}
      close
      open
      update without registering applications
      delay 2
      close
    end tell
  end tell
end run
APPLESCRIPT

# Copy the volume icon after Finder closes so Finder does not strip it.
cp macos/Resources/Rustkey.icns "$mount_dir/.VolumeIcon.icns"
SetFile -a C "$mount_dir"

sync
[ -f "$mount_dir/.DS_Store" ] || { echo "error: Finder did not write .DS_Store to $mount_dir" >&2; exit 1; }
rm -rf "$mount_dir/.fseventsd" 2>/dev/null || true
i=0
while ! hdiutil detach "$mount_dir" -quiet 2>/dev/null; do
  i=$((i + 1))
  if [ "$i" -ge 5 ]; then
    hdiutil detach "$mount_dir" -force -quiet
    break
  fi
  sleep 1
done
mount_dir=""

hdiutil convert "$rw_dmg" -format UDZO -imagekey zlib-level=9 -o "$tmp_dmg"
rm -f "$rw_dmg"
./scripts/sign.sh "$tmp_dmg" dmg
mv "$tmp_dmg" "$dmg"
rm -rf build/dmg
done=1
echo "Built $dmg; run make notarize to submit it"
