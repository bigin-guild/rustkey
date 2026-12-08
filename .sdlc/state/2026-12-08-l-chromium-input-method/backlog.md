# Backlog: 2026-12-08-l-chromium-input-method

Record: `docs/sdlc/changes/2026-12-08-l-chromium-input-method.md` · Branch: `2026-12-08-l-chromium-input-method` · Each slice gets a short `plan-B<n>.md` when it starts and ends as one commit on the branch.

| ID | Slice | FRs | ACs | Deps | Size | Status |
|---|---|---|---|---|---|---|
| B1 | Proof (gate): Rustkey answers as an input method, Chromium keys replace through one insertText; the user records Zalo web and the address bar | — | 1, 2 | — | M | done |
| B2 | Input-method bundle `dev.rustkey.inputmethod` built into Rustkey.app and installed on launch; routing (browsers through the input method, other apps through the tap, another source changes nothing); single insertText replacement with the one-letter fallback; shared settings; privacy and budget tests | — | 4, 5, 6, 7, 8, 9, 10, 11, 14 | B1 | L | todo |
| B3 | The menu moves into the input menu; no menu bar item and no English mode once the source is enabled (shortcut, per-app modes and their Settings rows hidden; today's English apps pass every key); the input method starts Rustkey; before enabling, today's behaviour plus "Add the Rustkey input source…" | — | 12, 13, 15, 16 | B2 | M | todo |
| B4 | README, onboarding text, CHANGELOG, cask and the prd §2.2 decision record | — | — | B3 | S | todo |
