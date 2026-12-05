# The app inside the DMG carries its own notarization ticket

## Why

**Request (verbatim):** "fix all items, except 7 as accepted" — from the audit's smaller items: staple the notarization ticket to the .app before packaging.

`make release` notarizes and staples `Rustkey.dmg` only. The ticket stays on the disk image: once the user drags `Rustkey.app` to Applications, the app itself carries none, so its first launch needs Gatekeeper to reach Apple's servers. Offline, or behind a filtering network, Gatekeeper can't confirm it and the user sees a warning for an app that was notarized. A ticket stapled to the app travels with it.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `notarize.sh` accepts a `.app` too: it zips it with `ditto -c -k --keepParent`, submits the zip, waits, then staples the app | A separate script | One place knows the profile and the submit command |
| `package.sh --notarize` notarizes and staples `Rustkey.app` after the signature checks and before the DMG is made; `release.sh` passes it | Notarizing only the DMG and stapling the app afterwards | A UDZO image is read-only, so the app inside can't be stapled once it's packed |
| Without `--notarize`, `package.sh` makes no network call | Always notarizing | `make dmg` stays a local step for testing the image |
| The DMG is still notarized and stapled after it is made | Notarizing only the app | The image is what the browser downloads and quarantines |

## Acceptance criteria

- **AC-001** Given an app, when `notarize.sh` runs on it, then it submits a zip of the app with the profile and `--wait`, staples the app itself, and leaves no zip behind.
- **AC-002** Given `package.sh --notarize` with a Developer ID app, then the app is stapled before the DMG is signed, and the DMG is made.
- **AC-003** Given `package.sh --notarize` and a submit that fails, then nothing is stapled and no DMG is made.
- **AC-004** Given `release.sh`, then it packages with `--notarize` before notarizing the DMG.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | scripts/test-staple.sh › notarize staples an app | `sh scripts/test-staple.sh notarize-app` |
| AC-002 | scripts/test-staple.sh › package staples the app first | `sh scripts/test-staple.sh package-staples` |
| AC-003 | scripts/test-staple.sh › a failed submit makes no DMG | `sh scripts/test-staple.sh package-fails` |
| AC-004 | scripts/test-staple.sh › release notarizes the app | `sh scripts/test-staple.sh release` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's signing section; `knowledge/runbooks/release.md` step 2
- [x] The change's record links the PRD section it implements — [prd.md §10](../prd.md#10-build-ký-code-và-phân-phối) (build, signing and distribution) and §8.6
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — partly: `scripts/test-staple.sh` runs the real `build.sh`, `ditto` and `package.sh` on the built app with stand-ins for `notarytool`, `stapler`, `codesign` and `hdiutil`; a real notarization was not run, since it needs the maintainer's Developer ID and sends the app to Apple. The next `make release` is the first real run

## Review

- **Recommended and chosen:** code (a new command flag, `package.sh --notarize`); chosen by the trigger list, not asked (low risk). UI and security did not fire.
- **Verdicts:** code → `.sdlc/.work/findings/2026-12-05-m-staple-app/code-reviewer-r1.md` FAIL, `code-reviewer-r2.md` PASS
- **Fixed:** M1 (a single test case deleted the developer's `Rustkey.app`): the script removes only an app it built; M2 (`package.sh` took any option as the DMG path and ignored a flag after it): strict argument parsing with a usage error; M3 (a stray image named `--notarize` from the test-first run): deleted before commit; M4 (the order check could pass without checking): a stand-in `hdiutil` confirms the packed app carries the ticket; L1 (a bundle path with a trailing slash wasn't zipped): `notarize.sh` branches on file type; L2 interrupt trap; L3 zip contents and a failed app submit tested; F1 neutral missing-file hint; F2 README wording; round 2's L6, FP1, FP2
- **Tickets:** M5 — if `notarytool submit --wait` exits 0 on an Invalid result, the release stops at the stapler error instead of printing Apple's log (the outcome stays safe: nothing stapled, no DMG); L4 — the staple tests add three universal builds to the shell suite
- **Drift and manual checks:** deviations for the new `--notarize` flag and two test changes (each re-red at Base); no real notarization run (see Definition of Done)

## Must never break

- `make dmg` still refuses an ad-hoc or runtime-less app and needs no network (`sh scripts/test-staple.sh package-local`: without `--notarize`, notarytool never runs).
- `notarize.sh Rustkey.dmg` behaves as before (`scripts/test-signing.sh`).
- `release.sh` still runs every check before the first build step.

## Failure modes

- Apple rejects the app → the submit fails, `set -e` stops before the DMG; the release has published nothing.

## Out of scope

- Sparkle or any in-app updater.
