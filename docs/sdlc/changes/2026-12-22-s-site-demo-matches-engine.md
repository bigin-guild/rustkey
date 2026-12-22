# The website's Telex demo types what Rustkey types

## Why

**Request (verbatim):** "xử lý hết luôn", to the 2026-12-22 code-health report's findings; this is CH-6.

The landing page has a box where a visitor tries Telex ([prd.md § 6](../prd.md) describes the engine it imitates). `site/telex.js` is a small composer of its own, and it gives three results the app doesn't.

**Proof**, the demo against `rustkey type` on `main`:

| Keys | Demo | Rustkey |
|---|---|---|
| `passs` | `pás` | `pass` (the page's own table, `site/index.html`, says `pass`) |
| `tasz` | `ta` (z removes the tone and is dropped) | `tasz` at the word's end (`táz` on screen: z is a letter) |
| `w`, `wa`, `tw` | `ư`, `ưa`, `tư` | `w`, `wa`, `tw` |

**Root cause:** `compose` has a `z` branch and a lone-`w` branch the engine doesn't have, and after a tone key undoes its tone it goes on reading keys as Telex keys, where the engine takes every later key as a letter (`tassaa` → `tasaa`).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Remove the two branches; once a tone key has undone its tone, every later key of the word is a letter. | Calling the engine from the page (WebAssembly) | A new build step and download for a demo; out of proportion. |
| A test script runs `site/telex.js` in the JavaScript engine macOS ships (`osascript -l JavaScript`), with the page's examples and the three cases, and `scripts/test-shell.sh` runs it. | Node | Not a tool the repo needs otherwise. |

## Acceptance criteria

- **AC-001** The demo shows `pass` for `passs`, takes keys as letters after a tone was undone (`tassaa` → `tasaa`, `tassdd` → `tasdd`), and treats `z` and a `w` with no vowel before it as letters (`taz`, `tasz` → `táz`, `w`, `wa`, `tw`); the page's examples still come out (`vieejt` → `việt`, `dduowcj` → `được`, `text` restored, `vn` → `Việt Nam`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | scripts/test-site-demo.sh › site demo | `sh scripts/test-site-demo.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG.md (Unreleased); the README doesn't describe the website's demo; no privacy claim changes
- [x] The change's record links the PRD section it implements — prd.md § 6, in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the demo's composer run by `sh scripts/test-site-demo.sh` (passs → pass, w → w, tasz → táz), expected values taken from `rustkey type` on main; not clicked through in a browser

## Must never break

- The page's own examples in the demo: `vieejt`, `dduowcj`, `text`, `more`, `cert`, `vn`, `mn`, `aa`, `ow`.
- `python3 scripts/build_site.py` still builds the site.

## Out of scope

- Everything else the engine does that the demo doesn't (VNI, the 100,000-word English check, Quick Telex): the demo's header comment says it is a small composer.

## Review

