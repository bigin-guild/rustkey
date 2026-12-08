# Plan B1: the proof (gate)

**Goal:** show that one `insertText(_:replacementRange:)` from an input method replaces a word in Chromium and Electron with no frame showing a selection, a missing or a doubled letter.

**How (throwaway, outside the repo):** `RustkeyProof.app` (`dev.rustkey.inputmethod.proof`), an `IMKServer` plus one `IMKInputController` linking `librustkey_ffi.a` (Telex, default settings). Per key: `vietkey_process_char`; on a replace, range = (caret − (backspaces − kept), backspaces − kept) with the caret from `selectedRange().location`, text = the tail after `kept`, one `insertText`; Command, Control or Option end the word and pass. Installed in `~/Library/Input Methods`, registered and enabled with `TISRegisterInputSource` and `TISEnableInputSource`; the user selects it. The event-tap Rustkey is quit during the test so keys are transformed once.

**Gate (the user, real key presses, 60 fps recordings scanned frame by frame):**
- AC-001 Zalo web chat in Chrome: `nhấp nháy` many times.
- AC-002 Chrome's address bar with a suggestion: `vieejt` → `việt`.
- AC-003 Orca's chat or prompt field: `nhấp nháy` many times.

**Pass:** no selection frame, no missing or doubled letter, right final text → B2. **Fail:** stop; the parked one-letter fix ships on its own (`## Decisions`).

**After the gate, for the user:** the bundle ID constraint (an input method's ID must contain `inputmethod`; Rustkey.app is `dev.rustkey.app`) reopens the one-process decision.

## Result (2026-12-08)

- AC-001 pass: Zalo web, every frame of recording 18.19.11 clean.
- AC-002 pass: address bar with suggestions ends right (recording 18.20.35).
- Orca's terminal (recording 18.19.54) appends instead of replacing; a DEL-prefixed insert fixes it but corrupts ordinary fields; Chrome and Electron report `length() == 0`, so no discriminator. Scope cut to the three browsers (Deviations).
- The proof's source is kept in `proof/` for B2 (its `ProofLog` and DEL branch are disabled).
- Bundle ID: the user chose renaming Rustkey (B3, AC-011).
