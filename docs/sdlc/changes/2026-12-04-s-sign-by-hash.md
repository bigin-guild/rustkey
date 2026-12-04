# Signing skips revoked certificates and signs by SHA-1

## Why

On the Intel Mac check (`build/intel-handoff/HANDOFF.md`), `make app` and `make test-shell` failed at signing: `Apple Development: Tâm Mai (XPHSV79BX9): ambiguous (matches … and … in login.keychain-db)`.

Request, verbatim: "scripts/sign.sh picks a signing identity by name, so codesign fails "ambiguous" when the keychain holds two certificates with the same name (here two revoked "Apple Development: Tâm Mai (XPHSV79BX9)"); it should skip revoked/invalid identities and sign by SHA-1 hash." (The user then said: "fix here".)

Proof: on this Mac, `security find-identity -v -p codesigning` lists `B852FD… "Apple Development: Tâm Mai (XPHSV79BX9)" (CSSMERR_TP_CERT_REVOKED)` and `1877F7…` with the same name and status, ahead of the valid `3A2536… "Apple Development: Tâm Mai (W7Y7RZHJ25)"`. Root cause: `sign.sh` takes the first `Apple Development:` name, revoked or not, and passes the name to `codesign`, which matches it against every certificate in the keychain.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Skip an identity whose `find-identity` line carries a `CSSMERR_` status after its name | Trusting `-v` alone | `-v` still lists revoked certificates, with the status appended |
| Pass the identity's SHA-1 to `codesign`, and keep using its name to choose the flags (Developer ID or Apple Development) | Passing the name | A name can match several certificates; the hash names exactly one |
| An explicit `RUSTKEY_SIGN_IDENTITY` (name or SHA-1) that matches a usable identity resolves to its hash; one that matches none (`-`, or a name only `codesign` knows) is passed through as given | Refusing an unknown override | Keeps `-` for ad-hoc and the existing override behaviour |

## Acceptance criteria

- **AC-001** Given a keychain listing two revoked identities with the same `Apple Development` name and a valid one, when `sign.sh` signs the app, then `codesign` receives the valid identity's SHA-1.
- **AC-002** Given a keychain whose only identities are revoked, when `sign.sh` signs the app, then it signs ad-hoc with the warning and exits 0.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | scripts/test-signing.sh › revoked duplicates | `sh ./scripts/test-signing.sh` |
| AC-002 | scripts/test-signing.sh › only revoked | `sh ./scripts/test-signing.sh` |

## Must never break

- Developer ID is preferred over Apple Development, and signs with the hardened runtime and a timestamp; Apple Development signs plainly; no identity signs ad-hoc with a warning (the existing cases in `test-signing.sh`, now expecting the hash).
- A disk image is signed only with a Developer ID; `package.sh` still refuses anything else.
- `make app` builds and signs on this Mac without `RUSTKEY_SIGN_IDENTITY`.

## Out of scope

- Removing the revoked certificates from the keychain (the user's call).
- The DMG and notarization flow, unchanged.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's signing paragraph names the revoked-certificate skip and signing by SHA-1
- [x] The change's record links the PRD section it implements — n/a: build tooling, no PRD section; the record links the handoff check it fixes
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `make app` on the Intel Mac with no override signs with `Apple Development: Tâm Mai (W7Y7RZHJ25)`, `codesign --verify --strict` passes, `lipo` lists x86_64 arm64; `make test-shell` passes

## Review

No review ran: no trigger fired.
