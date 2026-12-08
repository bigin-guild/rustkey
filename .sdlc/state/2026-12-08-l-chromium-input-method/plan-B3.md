# Part plan: 2026-12-08-l-chromium-input-method B3

**Record:** `docs/sdlc/changes/2026-12-08-l-chromium-input-method.md` · **Backlog:** [backlog.md](backlog.md)

Docs for the optional Rustkey input source: how to add it, what it changes, what it reads, and why it sits beside the tap.

## Tasks

1. **README** — no AC (docs)
   - Files: `README.md`
   - A section on the Rustkey input source (what it fixes in Chrome, Cốc Cốc and Edge, adding it in Keyboard → Input Sources, logging out if it isn't listed, everything else as before, the Google Docs limit); Injection strategies applies without it; Privacy says it reads only the caret position; Uninstall lists `~/Library/Input Methods/RustkeyInputMethod.app`.

2. **CHANGELOG** — no AC
   - Files: `CHANGELOG.md`
   - An Unreleased "Added" entry linking the record.

3. **Knowledge** — no AC
   - Files: `knowledge/decisions/input-method-for-chromium.md`, `knowledge/gotchas/input-method-bundle-id.md`, `knowledge/index.md`
   - The decision amending prd §2.2 (tap as the base, IMK for listed browsers, no marked text); the gotcha (ID needs text after `.inputmethod.`, enabling in code doesn't take, the icon refreshes only after logout).

## Verify

`verify.py --feature 2026-12-08-l-chromium-input-method`: every AC still passes; no code changes in this part.
