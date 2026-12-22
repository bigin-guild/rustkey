# Signing and notarization

## Why

**Request (verbatim):** "continue with signing and notarization — PRD §8.6 and §10 (roadmap priority 4): sign Rustkey with a stable Developer ID certificate instead of ad-hoc so the Accessibility permission survives rebuilds, build with the hardened runtime, and add a packaged, notarized distribution path using xcrun notarytool with credentials kept in the Keychain."

The app is ad-hoc signed today, so every rebuild changes its code identity and macOS can drop the Accessibility grant. Distribution outside the App Store is also impossible until the app is signed with a Developer ID certificate, hardened, bundled into a DMG and notarized. This change builds that path so it works the moment a certificate and a notary profile exist.

**The user's words:** This machine has no code-signing identity and no notary credentials. Asked what the change should target, the user chose: "Build the path now" — implement the full pipeline, fall back to ad-hoc for local builds, and verify signing and notarization once the certificate is installed.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Identity selection order: `RUSTKEY_SIGN_IDENTITY` when set, else the first `Developer ID Application` identity, else the first `Apple Development` identity, else ad-hoc | Requiring one hard-coded certificate name; auto-detection only | Team names differ between machines, and CI or a second certificate needs an explicit override without editing the script |
| Hardened runtime and a secure timestamp only for a Developer ID Application signature; an Apple Development signature stays plain | Applying `--options runtime --timestamp` to every signature | Notarization requires both on the notarized app; a local Apple Development build gains nothing from them, and timestamping adds a network round-trip to every rebuild |
| `make app` always works: with no identity it signs ad-hoc and warns on stderr | Failing the build when no certificate is installed | Contributors and this machine must still be able to build and run the app; only the distribution path requires a certificate |
| `scripts/package.sh` refuses to build a DMG unless the app carries an `Authority=Developer ID Application` signature | Packaging whatever signature exists and letting notarization fail later | A DMG that cannot be notarized is worse than a clear error before the minutes-long upload |
| Distribution artifact: `Rustkey.dmg` made by `hdiutil` with an `/Applications` symlink, signed, submitted to `notarytool`, then stapled | Zipping the `.app`; notarizing the app and the DMG separately | The PRD's Makefile names a `dmg` target and a DMG gives drag-install; one submission of the signed DMG covers its contents |
| Notary credentials live in a `notarytool` Keychain profile, default name `rustkey-notary`, overridable with `RUSTKEY_NOTARY_PROFILE` | Passing `--apple-id` and `--password` on the command line | Command-line credentials leak into shell history and the process list; `store-credentials` keeps them in the Keychain |
| `RUSTKEY_SIGN_IDENTITY=-` means ad-hoc explicitly | A separate flag | `-` is codesign's own ad-hoc identity, and it lets the package-refusal path be tested on any machine |

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** Given a Developer ID Application identity (from `security find-identity` or `RUSTKEY_SIGN_IDENTITY`), when `sign.sh` signs an app, then `codesign` receives that identity with `--options runtime` and `--timestamp`. — prd.md §8.6
- **AC-002** Given only an Apple Development identity, when `sign.sh` signs an app, then `codesign` receives that identity without `--options runtime` or `--timestamp`. — prd.md §8.6
- **AC-003** Given no signing identity, when `sign.sh` signs an app, then it signs ad-hoc (`--sign -`), prints a warning naming the consequence, and exits 0. — prd.md §8.6
- **AC-004** Given an app signed with anything other than a Developer ID Application certificate, when `package.sh` runs, then it exits non-zero with an error naming the missing certificate and creates no `Rustkey.dmg`. — prd.md §8.6, §10
- **AC-005** Given a DMG, when `notarize.sh` runs, then it submits the DMG to `notarytool` with the Keychain profile from `RUSTKEY_NOTARY_PROFILE` (default `rustkey-notary`) and `--wait`, and staples the ticket after success; a missing DMG is a clear error. — prd.md §8.6
- **AC-006** manual — Given a Developer ID certificate and a stored notary profile, when `make dmg && make notarize` run, then the DMG is signed, notarized and stapled and `spctl -a -vv Rustkey.app` accepts the app. — prd.md §8.6, §10
- **AC-007** manual — Given a stable certificate, when the app is rebuilt with `make app` after Accessibility was granted, then typing still works without re-granting the permission. — prd.md §8.6

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `scripts/test-signing.sh` › Developer ID case | `sh ./scripts/test-signing.sh` |
| AC-002 | `scripts/test-signing.sh` › Apple Development case | `sh ./scripts/test-signing.sh` |
| AC-003 | `scripts/test-signing.sh` › no-identity case | `sh ./scripts/test-signing.sh` |
| AC-004 | `scripts/test-signing.sh` › package refusal case | `sh ./scripts/test-signing.sh` |
| AC-005 | `scripts/test-signing.sh` › notarize case | `sh ./scripts/test-signing.sh` |
| AC-006 | manual | Needs a paid Developer ID certificate and a stored notary profile on the machine running it |
| AC-007 | manual | Needs the stable certificate installed and a prior Accessibility grant |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Build and run and new Signing and distribution sections name the identity order, the ad-hoc fallback, the hardened-runtime requirement and the `make dmg` / `make notarize` flow
- [x] The change's record links the PRD section it implements — AC-001–AC-004 cite prd.md §8.6 (AC-004 also §10); AC-005/AC-006 cite §8.6 and §10; AC-007 cites §8.6
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `make app` rebuilt the app with the change (ad-hoc fallback with its warning); the packaging and notarization scripts were exercised by their tests; real signing/notarization stays manual (AC-006, AC-007) until a certificate is installed

## Must never break

- `make app` still builds and signs on a machine without a certificate (ad-hoc fallback with a warning), so contributors are never blocked.
- With a stable identity present, rebuilding keeps the app's Accessibility grant (the reason for the change).
- No script reads, prints or passes notarization credentials; only the Keychain profile name is referenced.
- The engine and shell behaviour is untouched: no runtime code and no key path changes.

## Failure modes

- No certificate on the machine → ad-hoc signature, warning, and `package.sh` refuses; AC-003, AC-004.
- An Apple Development certificate only → `package.sh` refuses before uploading anything; AC-004.
- A wrong or missing notary profile → `notarytool` exits non-zero, `set -e` stops the script before stapling, and the DMG stays for a retry.
- A network failure during submission → same as above; nothing is stapled and the DMG is left untouched.
- An identity name or team name containing spaces → every use is quoted; the test uses a name with spaces.
- `hdiutil` failing → no DMG, non-zero exit; the script never signs a missing file.

## Out of scope

- Obtaining the paid Apple Developer account, installing the certificate, or storing the notary profile — the user does that once.
- Building a universal `arm64 + x86_64` binary (the app builds for the host architecture today; the PRD defers universal).
- `make install` to `/Applications`, auto-update, App Store distribution, and per-arch builds.
- Notarizing the `.app` and the DMG as separate submissions; the signed DMG submission covers the app it contains.

## Review

- **Recommended and chosen:** Security and Code. Security fires on `Risk: high` (signing identity and notary credentials); Code fires because `## Public Surface` adds `make dmg`, `make notarize` and two environment variables. The user chose both when asked. The built-in code-review skill targets a pull request and this repo has no remote, so both ran as `sdlc:code-reviewer` agents on fresh contexts.
- **Verdicts:** security r1 → `.sdlc/.work/findings/2026-12-04-m-signing-notarization/security-r1.md` → PASS (SEC-1 low fixed; SEC-2 low ticketed). code-reviewer r1 → `code-reviewer-r1.md` → FAIL (CR-1 and CR-2 medium, CR-3 medium unconfirmed; CR-4–CR-8 lows); r2 → `code-reviewer-r2.md` → PASS (every round-1 finding gone in every instance; R2-1 low fixed, R2-2 low ticketed, R2-4 fixed in passing; no new high).
- **Fixed:** CR-1 the detection and default-profile test cases clear both overrides; CR-2 the tests stash and restore an existing `Rustkey.app`; CR-3/R2-1 a SHA-1 or bare-name override is resolved to its `security find-identity` name, `package.sh` refuses an app without `Runtime Version=`, and `sign.sh` fails closed for a DMG unless the identity is a Developer ID Application; CR-4 a Developer-ID-second fixture and an override-with-detection case; CR-5 the DMG signing branch; CR-6 submit-before-staple ordering and a failed submit; CR-7 the image is built and signed under `build/` and moved into place only after signing; CR-8/SEC-1 the DMG can no longer fall back to ad-hoc; R2-4 temp files are removed on failure.
- **Tickets:** SEC-2/R2-2 `package.sh` greps `codesign -dv` instead of running `codesign --verify --deep --strict` before packaging — defense in depth beyond AC-004.
- **Drift and manual checks:** two `test-change` deviations (`test-signing.sh`, both in `## Deviations`); the five Run cells invoke the script through `sh` because `verify.py red --at` copies test files without the executable bit (the user accepted that trust-anchor change). AC-006 (a real `make dmg && make notarize` with a certificate) and AC-007 (Accessibility survives a rebuild) are manual and were not run: no certificate exists on this machine. `make app` was rebuilt with the change and signs ad-hoc with its warning; everything else is covered by the signing suite. The `Runtime Version=` assumption in packaging is proven only by AC-006.
- **Security:** no critical or high security finding; SEC-2 is ticketed. No dependency was added, so there is no dependency audit, and no credential is read, printed or passed on a command line.
- **Lessons filed:** [script tests and `verify.py red --at`](../../../knowledge/gotchas/script-tests-and-red-at.md) — the temporary-worktree copy lacks the executable bit.
- **Manual checks, after ship (2026-12-04):** with the "Developer ID Application: BIGIN JSC (8YMJNX6QJT)" certificate installed, `make app` signed with the hardened runtime and a timestamp (`codesign --verify --deep --strict` passes; the app links only system libraries). AC-006: `make dmg && make notarize` was accepted by the notary service (submission `1f947920-f005-4106-9255-b3829e5c8813`) and stapled; `spctl` reports `Rustkey.dmg` and `Rustkey.app` as accepted, source "Notarized Developer ID". AC-007: after one Accessibility grant, the rebuilt app relaunched without a prompt and `vieejt ` typed `việt ` (user-confirmed).

