#!/bin/sh
# Render the share images from docs/site/og-card.html with headless Chrome:
# site/assets/og.png (Vietnamese) and site/assets/og-en.png (English), 1200×630.
# The card's version tag is softwareVersion from site/index.html, so run this
# after bumping it (knowledge/runbooks/release.md).
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
chrome=${CHROME:-"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"}
[ -x "$chrome" ] || { echo "render_og: Chrome not found; set CHROME" >&2; exit 1; }

version=$(sed -n 's/.*"softwareVersion": "\([^"]*\)".*/\1/p' "$root/site/index.html")
[ -n "$version" ] || { echo "render_og: no softwareVersion in site/index.html" >&2; exit 1; }

render() { # lang, output
  "$chrome" --headless --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --window-size=1200,630 --virtual-time-budget=3000 \
    --screenshot="$2" "file://$root/docs/site/og-card.html?lang=$1&version=$version" 2>/dev/null
  size=$(sips -g pixelWidth -g pixelHeight "$2" | awk '/pixel/ {printf "%s ", $2}')
  [ "$size" = "1200 630 " ] || { echo "render_og: $2 is $size, not 1200 630" >&2; exit 1; }
  echo "render_og: wrote ${2#"$root"/} (v$version, $1)"
}

render vi "$root/site/assets/og.png"
render en "$root/site/assets/og-en.png"
