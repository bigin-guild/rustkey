# The DMG opens in a laid-out window with a Đông Sơn drum background

## Why

Opening `Rustkey.dmg` showed a plain Finder window with the app and the Applications link wherever Finder put them, and no hint of what to do. The installer now shows where to drag, with the same Đông Sơn drum motif as the website and share cards.

Shipped in 0.5.5 by #122; this record and the packaging test fakes came after.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Build a read-write HFS+ image, lay its window out with Finder through AppleScript, then convert to UDZO | `create-dmg` or another dependency | no new tool to install for a release; the layout lives in `scripts/package.sh` |
| Copy `.VolumeIcon.icns` after Finder closes the window | copy it into the source folder | Finder drops a volume icon it finds while laying out the window |
| Bake the hint into the background image, in Vietnamese only | a text file in the window, or both languages | one image that fits in 660×400 pt; most of Rustkey's users read Vietnamese |

## Acceptance criteria

- **AC-001** The DMG has `.background/background.tiff`, and packaging stops if Finder did not write the window layout (`.DS_Store`).
- **AC-002** The volume has Rustkey's icon.
- **AC-003** Packaging still refuses an app that isn't signed with Developer ID and the hardened runtime, and signs the DMG it builds.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001, AC-002 | scripts/test-staple.sh (fake `hdiutil` checks the background; fake `SetFile` checks the volume icon) | `sh scripts/test-staple.sh` |
| AC-003 | scripts/test-signing.sh (package cases, with `hdiutil`, `osascript` and `SetFile` faked) | `sh scripts/test-signing.sh` |

## Definition of Done

- [x] README and docs updated where behaviour changed: CHANGELOG 0.5.5
- [x] A user-visible change tried by hand: the released v0.5.5 DMG opened in Finder and checked by the user (layout, background, volume icon), 2026-12-10
- [x] The released v0.5.5 `Rustkey.dmg` checked: notarized and stapled (`spctl`: Notarized Developer ID), UDZO; holds `.background/background.tiff` identical to the repo's, `.VolumeIcon.icns` with the custom-icon flag set, and a `.DS_Store` carrying the window and icon positions; the app inside is 0.5.5 (17), notarized and stapled

## Must never break

- `scripts/package.sh` refuses an ad-hoc or non-runtime app and leaves no DMG.
- `--notarize` staples the app before it is packed.

## Notes

- Packaging now needs a logged-in desktop session, with Automation permission for the terminal to control Finder. `scripts/release.sh` can't run over SSH or headless.
- The drum motif in `macos/Assets/dmg-background.tiff` and `site/assets/dong-son.png` is [File:Trống đồng Đông Sơn.svg](https://commons.wikimedia.org/wiki/File:Tr%E1%BB%91ng_%C4%91%E1%BB%93ng_%C4%90%C3%B4ng_S%C6%A1n.svg) on Wikimedia Commons, by User:Baokhang48812002, released into the public domain (no attribution required).
