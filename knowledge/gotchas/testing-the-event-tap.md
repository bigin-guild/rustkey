---
type: gotcha
title: Testing the macOS event tap
description: Synthetic input bypasses CGEventTap; only a real key press exercises it
---

# Testing the event tap

`System Events` (`keystroke`, `key code`) and `orca computer press-key` inject input below the HID event tap, so a `CGEventTap` created at `.cghidEventTap` never sees it. A "typed" test then shows the raw characters even when the tap and the engine work.

- Confirm the tap started: the app stays alive only when Accessibility is granted and `CGEvent.tapCreate` returned a tap.
- Verify transforms with a physical key press; an automated poster must post at `kCGHIDEventTap` from a trusted process.
- An ad-hoc signed bundle loses its Accessibility grant on every rebuild; re-grant before testing.
- Escape right after a converted word undoes it; the second time the same keys are rolled back, Rustkey writes them to `~/Library/Application Support/Rustkey/learned_words.txt`, and the word stays unconverted from then on, in every app. An automated check that types the same word and closes Spotlight or a dialog with Escape more than once teaches it: end the word first (a space), or remove what it taught afterwards (quit Rustkey, edit the file, relaunch).
