# Product

<!-- impeccable:product-schema 1 -->

## Platform

web (this record covers the marketing site; the product itself is a native macOS app whose UI follows `docs/sdlc/design-system.md`)

## Stack

Static HTML/CSS in `site/`, hand-written with no build tooling. Cloudflare Pages runs `scripts/build_site.py` (copies `site/` and derives the English page at `/en/`) and serves it at https://rustkey.bigin.vn/ on every push to `main` (knowledge/runbooks/site-deploy.md).

## Users

Vietnamese typists on macOS 13+ who are fed up with the built-in Vietnamese input method (underlined composition, dropped or doubled letters in Chrome, Word, Spotlight, chat apps) or with third-party IMEs, and want to switch. They arrive wanting to know whether Rustkey types cleanly in their apps and how to install it. The site is bilingual: Vietnamese first, with an English toggle.

## Product Purpose

Rustkey is a Vietnamese input method for macOS: a pure-Rust Telex and VNI engine plus a Swift shell that taps keys and injects the finished word. There is no underlined composition and no raw keys left behind. Success means a visitor installs it (Homebrew cask or the notarized DMG) and grants Accessibility access.

## Positioning

- Injects the transformed word directly instead of composing with an underline, with a per-app injection strategy (Chrome/Cốc Cốc/Edge, Terminal/Cursor, Adobe, everything else).
- Mixed English/Vietnamese typing: English words come back as typed at the word's end (`text`, `cert,`, `more`), checked against a built-in English list and the list of real Vietnamese syllables; Escape teaches it a word for good.
- Privacy by construction: never logs keys, never uses the clipboard, opens no network connection except one HTTPS GET when the user clicks "Check for Updates…".
- Open source under GPL-3.0, with a pure-Rust engine that depends on nothing beyond `std`.

## Capabilities and Constraints

Telex and VNI; old/new tone style (`hòa` / `hoà`); per-app language memory (terminals, IDEs, Adobe start in English); switch shortcut (Option+Z by default, custom chords or modifier taps) and Globe key; abbreviations (`vn` → `Việt Nam`), editable and importable as TSV; optional sentence capitals; learned words; keyboard layouts AZERTY, QWERTZ, Dvorak, Colemak; Vietnamese or English interface; universal binary for Apple Silicon and Intel; opens at login from Applications; Secure Input is respected.

Install: `brew install --cask bigin-guild/tap/rustkey`, or the DMG from GitHub Releases (https://github.com/bigin-guild/rustkey/releases). Current version 0.2.0. Requires macOS 13 or newer.

## Brand Commitments

- Name: Rustkey (the app icon's metadata writes "RustKey"; prose uses "Rustkey").
- The RK monogram: `macos/Assets/rustkey-rk-mark.svg`, app icon `macos/Assets/rustkey-icon.svg` (black mark on a white rounded tile).
- Voice: plain and factual, as in the README. Say what happens, with concrete keystroke examples (`vieejt` → `việt`). No hype.

## Evidence on Hand

README behaviour descriptions and keystroke examples, the CHANGELOG, the GPL-3.0 LICENSE, the icon and mark SVGs. No testimonials, user counts, benchmarks, press or screenshots exist; do not invent them.

## Product Principles

1. Show the typing; a keystroke turning into a word is the proof.
2. Never claim what the README does not say.
3. Install is one line; keep it one step away from everything else on the page.
4. Privacy is stated precisely, never vaguely.

## Accessibility & Inclusion

WCAG 2.1 AA. Vietnamese diacritics must render correctly in every chosen typeface (check stacked marks such as ệ, ặ, ỗ, ữ).
