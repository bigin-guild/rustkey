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

tmp_dmg="build/Rustkey.dmg"
done=0
cleanup() {
  if [ "$done" = "0" ]; then
    rm -f "$tmp_dmg"
    rm -rf build/dmg
  fi
}
trap cleanup EXIT

rm -f "$tmp_dmg"
rm -rf build/dmg
mkdir -p build/dmg
cp -R Rustkey.app build/dmg/
ln -s /Applications build/dmg/Applications
hdiutil create -volname Rustkey -srcfolder build/dmg -ov -format UDZO "$tmp_dmg"
./scripts/sign.sh "$tmp_dmg" dmg
mv "$tmp_dmg" "$dmg"
rm -rf build/dmg
done=1
echo "Built $dmg; run make notarize to submit it"
