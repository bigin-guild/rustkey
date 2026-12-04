# 2026-12-04-m-signing-notarization
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-signing-notarization.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 9 files)
Risk: high   (code-signing identity and notarization credentials)
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: cf316f3
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: cf316f3 tree 0d4d58436ceb518eb4de45ee7f59074b77f2d335
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- build.sh ends with codesign --force --sign - "$app"; replace it with ./scripts/sign.sh "$app"
- The no-identity fallback keeps make app working; package.sh checks codesign -dv --verbose=2 for Authority=Developer ID Application before making a DMG
- notarize.sh defaults to Rustkey.dmg and takes an optional path argument so tests can use a temp file
- Test fakes put security, codesign and xcrun first on PATH and log their arguments

## Tasks
1. **Signing** — AC-001 AC-002 AC-003
   - Files: `scripts/sign.sh`, `scripts/build.sh`
2. **Packaging** — AC-004
   - Files: `scripts/package.sh`, `Makefile`, `.gitignore`
3. **Notarization** — AC-005
   - Files: `scripts/notarize.sh`, `Makefile`
4. **Tests** — AC-001 AC-002 AC-003 AC-004 AC-005
   - Files: `scripts/test-signing.sh`, `scripts/test-shell.sh`
5. **Docs** — AC-006 AC-007
   - Files: `README.md`

## Public Surface
- command `make dmg` — AC-004
- command `make notarize` — AC-005
- env `RUSTKEY_SIGN_IDENTITY` — AC-001
- env `RUSTKEY_NOTARY_PROFILE` — AC-005

## Test lock
- `scripts/test-signing.sh` sha256:3df329224da50260a73ef85b1900fbabc74ce25f321142fb785891110e1f94e0

## Gate log
- 2026-12-04 Stage 1: pass
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 test-change scripts/test-signing.sh What: clears RUSTKEY_SIGN_IDENTITY and RUSTKEY_NOTARY_PROFILE in the detection and default-profile cases, stashes and restores Rustkey.app around the package tests, and adds identity-precedence, DMG-signing, hardened-runtime-guard and failed-submit cases. Why: the round-1 reviews found the suite inherited developer overrides, replaced a signed build, and never exercised DMG signing, the runtime guard or staple ordering. Effect: the suite is hermetic, leaves an existing app untouched, and pins the packaging and notarization guards.
- 2026-12-04 test-change scripts/test-signing.sh What: adds a SHA-1 override case and makes the identity fixtures use real 40-character hashes. Why: round-2 R2-1 showed a hash override skipped the hardened runtime and timestamp. Effect: an override by hash now resolves to the Developer ID name and signs with both.

## Open questions
-
