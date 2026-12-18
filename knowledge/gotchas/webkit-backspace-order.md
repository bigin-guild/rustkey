---
type: gotcha
title: WebKit handles a text event before the Backspace posted just ahead of it
description: WKWebView apps (Tauri) lose marks on the tap; probe them with a tiny WKWebView app
---

# WebKit handles a text event before the Backspace posted just ahead of it

**What happens.** In a WKWebView (Tauri apps, any app on the system WebKit), a replacement posted as Backspace then text, with no wait, often reaches the page in the other order: the text goes in, then the late Backspace deletes it. `tieesng` gives `tiêng`; the page also paints between the events, so the word flickers. Measured 2026-12-13: no wait, 0 of 5 words right; 5 ms, 19 of 20; 10 and 15 ms, 20 of 20. One `insertText(_:replacementRange:)` through the input method arrives as `insertReplacementText` and is always right.

**How to reproduce without the user's apps.** Build a small AppKit app holding a `WKWebView` with a `<textarea>` (or a contenteditable `div`), log `keydown`, `beforeinput` and `input` with the field's value, and post real key events at `.cghidEventTap` from the shell: Rustkey's tap sees those (gotchas/testing-the-event-tap.md). Give the app's bundle a listed ID (`com.microsoft.edgemac`) to try the input method's path with no code change. The record: `docs/sdlc/changes/2026-12-13-m-webkit-app-typing.md`.

**An app with no bundle ID.** A Tauri dev binary run from `target/debug` reports no bundle ID, so it is recognised from its process's executable (`InputRoute.isWebKitTarget`). It types on the tap with the 15 ms pause, never through the input method, which knows its client only by bundle ID.

**Related.** `NSLocalizedString(` with its key on the next line is invisible to `scripts/test-localization.sh`, which greps the key on the same line; keep the key on that line.
