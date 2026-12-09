# Backlog: 2026-12-08-l-chromium-input-method

Record: `docs/sdlc/changes/2026-12-08-l-chromium-input-method.md` · Branch: `2026-12-08-l-chromium-input-method` · Each slice gets a short `plan-B<n>.md` when it starts and ends as one commit on the branch.

| ID | Slice | FRs | ACs | Deps | Size | Status |
|---|---|---|---|---|---|---|
| B1 | Proof (gate): Rustkey answers as an input method, Chromium keys replace through one insertText; the user records Zalo web and the address bar | — | 1, 2 | — | M | done |
| B2 | Input-method bundle `dev.rustkey.inputmethod.Rustkey` built into Rustkey.app and installed on launch; routing (listed browsers through the input method while its source is selected, everything else through the tap as 0.4.7); single insertText replacement; shared settings; privacy and budget tests | — | 4, 5, 6, 7, 8, 9, 10, 11 | B1 | L | done |
| B3 | README (adding the Rustkey input source, what it changes), CHANGELOG, the prd §2.2 decision record, knowledge gotchas (input method ID, enabling) | — | — | B2 | S | done |
| B4 | The tap in Chrome, Cốc Cốc and Edge selects only the changed letters (Shift+Left each), not the whole word; Spotlight keeps whole word | — | 6, 17, 18 | B2 | S | done |
| B5 | Install replaces a same-version copy with other contents; the input method passes keys through while an older Rustkey (0.4.7) runs | — | 19, 20, 21 | B2 | S | done |
