---
type: runbook
title: Releasing Rustkey and updating the Homebrew tap
description: make release, then push the cask to bigin-guild/homebrew-tap
---

# Release

Needs this Mac's Developer ID certificate, the `rustkey-notary` profile, a `gh` login with push access to `bigin-guild/rustkey` and `bigin-guild/homebrew-tap`, and Xcode as the active developer directory (`xcode-select -p`; the Command Line Tools can't build `@State`, see [swiftui-macros-need-xcode.md](../gotchas/swiftui-macros-need-xcode.md)).

1. Raise `CFBundleShortVersionString` (and `CFBundleVersion`) in `macos/Info.plist`, merge it, and check out `main` with a clean tree.
2. Run `make release`. Before building, it stops if the version isn't `<major>.<minor>.<patch>`, the tree is dirty, HEAD isn't on `bigin-guild/rustkey`, `gh` isn't logged in to github.com, or the version's release or tag already exists. It then builds and signs the app, notarizes and staples `Rustkey.app` itself, packs and signs `Rustkey.dmg`, then notarizes and staples the image (two notarization waits), publishes the GitHub Release `v<version>` at the current commit, and writes the cask to `build/rustkey.rb`. Keep both staples and the asset name `Rustkey.dmg`: "Update Now" downloads `releases/download/v<version>/Rustkey.dmg` and checks the image and the app offline (no network during the signature check, constitution §III), so an unstapled image or app makes every in-app update fail and fall back to the download link.
3. Update the tap:

   ```sh
   tap="$(mktemp -d)/homebrew-tap"
   gh repo clone bigin-guild/homebrew-tap "$tap"
   mkdir -p "$tap/Casks"
   cp build/rustkey.rb "$tap/Casks/rustkey.rb"
   git -C "$tap" add Casks/rustkey.rb
   git -C "$tap" commit -m "rustkey <version>" && git -C "$tap" push
   ```

   If a step after the upload fails, `make release` leaves the release as a draft and prints the command that deletes it. Delete it and run `make release` again.

4. Check it: `brew update && brew audit --cask --online bigin-guild/tap/rustkey`, then `brew upgrade --cask rustkey`. Run `spctl -a -vv /Applications/Rustkey.app` and expect `source=Notarized Developer ID`.
5. Update the website's version in `site/index.html`: the nav tag (`v<version>`), `softwareVersion` in the JSON-LD block in `<head>`, and the `?v=` on `og:image`. Then run `scripts/render_og.sh` to redraw the share images (`site/assets/og.png`, `og-en.png`) with the new version tag. `python3 scripts/build_site.py` fails if `og:image` and `softwareVersion` differ. Merging to `main` redeploys the site.

A cask's `sha256` must match the uploaded DMG byte for byte. Never rebuild the DMG after `make release` has uploaded it.

Gotchas:

- **`gh release create --target` needs the full commit SHA.** A short one fails with `HTTP 422: Invalid target_commitish`. The script passes `git rev-parse HEAD`.
- **Homebrew 7 trusts a tap's casks only one at a time.** `brew install --cask bigin-guild/tap/rustkey` trusts the cask it names, and `brew uninstall` drops that trust again. Before that, `brew audit` and other commands refuse it with "untrusted tap". On a fresh machine, run `brew trust --cask bigin-guild/tap/rustkey` first.
- **To test the cask without touching `/Applications`, install it elsewhere:** `brew install --cask --appdir=<dir> bigin-guild/tap/rustkey`. Then `brew uninstall --cask rustkey`, so that Homebrew stops tracking that folder. The cask's `uninstall quit: "dev.rustkey.app"` also quits any running Rustkey, a dev build included, so relaunch it afterwards.
