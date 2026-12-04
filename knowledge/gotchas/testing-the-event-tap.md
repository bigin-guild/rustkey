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
