---
version: 1
slug: "site-index-html"
primary_target: "site/index.html"
related_targets: []
---

# Surface: Rustkey landing page (site/index.html)

Mode: Persuade. Audience: Vietnamese typists on macOS 13+ who are fed up with the underline and dropped letters of the built-in input method or another IME. Action: install, either with the brew cask command (copy) or the notarized DMG from GitHub Releases. Proof: the typing itself (keystrokes → finished word) plus the README's own examples (English auto-restore, abbreviations, VNI). Bilingual: Vietnamese at `/`, English at `/en/` (generated at build time); the toggle switches in place, keeps the URL in step and is remembered. Hosted on Cloudflare Pages at rustkey.bigin.vn.

Chosen after two re-rolled hands: the user asked for "cleaner, more product-like" (the category standard, played straight). The craft bar is Linear / Raycast: precise, confident tool pages. No world costume.

## Direction contract

THESIS: The page proves Rustkey by typing. A live demo field, the keys lighting as keycaps and the word landing finished with no underline, is the hero. It refuses the icon-and-feature-grid Mac utility page and any screenshot standing in for the proof.

OWN-WORLD: Cool near-white ground (#F7F7F5 family), ink near-black, one vermilion accent kept for the caret, the active key and the primary action. Be Vietnam Pro (drawn by Vietnamese designers, so the stacked marks are native) in display weights at large sizes. JetBrains Mono only for literal keys and commands. Keycaps drawn in CSS. Hairline borders, no cards-as-structure, no gradients.

STORY: A visitor sees `vieejt` turn into `việt` cleanly, trusts that it handles mixed English, reads the exact privacy terms, and copies the brew line or downloads the DMG.

FIRST VIEWPORT: Left-aligned headline at display scale ("Gõ tiếng Việt trên Mac, không còn gạch chân." / "Type Vietnamese on your Mac, with no underline."; "trên Mac" names the platform in the first line, because a first-time visitor has to know it is a macOS input method). Below it the brew command with copy, the DMG button and a requirements line. Then a full-width demo stage: a mock text field typing examples, with a keycap strip under it showing each raw key; click into it to type with the in-browser Telex. Nav: RK mark, section links, VI/EN, GitHub.

FORM: canon (the category standard at full craft), chosen by the user after two re-rolls; seed:2f87c377a8787810.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
