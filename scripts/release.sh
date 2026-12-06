#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

# The cask downloads from this repository, whatever the checkout's remotes say.
repo="bigin-guild/rustkey"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' macos/Info.plist)"
tag="v$version"

# Checked before the minutes-long build and notarization. Each lookup runs on its
# own line, so a failed one stops the script instead of reading as "nothing there".
sh ./scripts/cask.sh --check-version "$version"
if ! changes="$(git status --porcelain)"; then
  echo "error: could not read the working tree" >&2
  exit 1
fi
if [ -n "$changes" ]; then
  echo "error: the working tree has uncommitted changes; a release must match a commit" >&2
  exit 1
fi
if ! gh auth status --hostname github.com > /dev/null 2>&1; then
  echo "error: gh is not logged in to github.com; run gh auth login" >&2
  exit 1
fi
head="$(git rev-parse HEAD)"
if ! gh api "repos/$repo/commits/$head" > /dev/null 2>&1; then
  echo "error: HEAD $head is not on $repo; push it first, since the release is tagged at this commit" >&2
  exit 1
fi
if lookup="$(gh release view "$tag" --repo "$repo" 2>&1)"; then
  echo "error: release $tag already exists; raise CFBundleShortVersionString in macos/Info.plist" >&2
  exit 1
fi
case "$lookup" in
  *"release not found"*) ;;
  *)
    echo "error: could not check for release $tag: $lookup" >&2
    exit 1 ;;
esac
# gh release create reuses an existing tag and ignores --target.
if ! tags="$(git ls-remote --tags "https://github.com/$repo" "refs/tags/$tag")"; then
  echo "error: could not check for tag $tag on $repo" >&2
  exit 1
fi
if [ -n "$tags" ]; then
  echo "error: tag $tag already exists on $repo without a release; delete it or raise the version" >&2
  exit 1
fi

./scripts/package.sh --notarize Rustkey.dmg
./scripts/notarize.sh Rustkey.dmg

# A draft until the cask is written, so a failed step leaves nothing public.
published=0
created=0
hint() {
  if [ "$created" = 1 ] && [ "$published" = 0 ]; then
    echo "error: release $tag was left as a draft; delete it with gh release delete $tag --repo $repo --yes and run make release again" >&2
  fi
}
trap hint EXIT
gh release create "$tag" Rustkey.dmg --repo "$repo" --draft --target "$head" --title "Rustkey $version" --generate-notes
created=1
mkdir -p build
sh ./scripts/cask.sh "$version" Rustkey.dmg > build/rustkey.rb
gh release edit "$tag" --repo "$repo" --draft=false
published=1
echo "Released $tag; copy build/rustkey.rb to Casks/rustkey.rb in bigin-guild/homebrew-tap and push it"
