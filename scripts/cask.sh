#!/bin/sh
set -eu

check_version() {
  # A case pattern sees the whole value; grep would accept one good line of several.
  case "$1" in
    *[!0-9.]* | .* | *. | *..* | "")
      echo "error: version $1 is not <major>.<minor>.<patch>" >&2
      return 1 ;;
  esac
  if [ "$(printf '%s' "$1" | tr -cd . | wc -c | tr -d ' ')" != 2 ]; then
    echo "error: version $1 is not <major>.<minor>.<patch>" >&2
    return 1
  fi
}

if [ "$#" -eq 2 ] && [ "$1" = "--check-version" ]; then
  check_version "$2"
  exit
fi
if [ "$#" -ne 2 ]; then
  echo "usage: cask.sh <version> <dmg> | cask.sh --check-version <version>" >&2
  exit 1
fi
version="$1"
dmg="$2"

check_version "$version"
if [ ! -f "$dmg" ]; then
  echo "error: $dmg not found; run make dmg first" >&2
  exit 1
fi
# On its own line so a failing shasum stops the script instead of printing an empty checksum.
digest="$(shasum -a 256 "$dmg")"
sum="${digest%% *}"
case "$sum" in
  *[!0-9a-f]* | "")
    echo "error: could not checksum $dmg" >&2
    exit 1 ;;
esac
if [ "${#sum}" -ne 64 ]; then
  echo "error: could not checksum $dmg" >&2
  exit 1
fi

cat <<CASK
cask "rustkey" do
  version "$version"
  sha256 "$sum"

  url "https://github.com/bigin-guild/rustkey/releases/download/v#{version}/Rustkey.dmg"
  name "Rustkey"
  desc "Vietnamese Telex and VNI input method"
  homepage "https://github.com/bigin-guild/rustkey"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :ventura"

  app "Rustkey.app"

  uninstall quit: "dev.rustkey.app"

  zap trash: [
    "~/Library/Application Support/Rustkey",
    "~/Library/Preferences/dev.rustkey.app.plist",
  ]

  caveats <<~EOS
    Rustkey needs Accessibility access to read the keyboard. Open Rustkey, then
    turn it on in System Settings → Privacy & Security → Accessibility.
  EOS
end
CASK
