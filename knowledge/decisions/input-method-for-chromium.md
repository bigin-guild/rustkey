---
type: decision
title: An input method for Chromium browsers, beside the tap
description: Amends prd §2.2; the tap stays the base, IMK types only in listed browsers
---

# An input method for Chromium browsers, beside the tap

Amends `docs/sdlc/prd.md` §2.2 (CGEventTap over IMK). Record: `docs/sdlc/changes/2026-12-08-l-chromium-input-method.md`.

**Context.** Every tap replacement is two events (select or backspace, then text). Chrome, Cốc Cốc and Edge paint between them, so the selection flashes; one event carrying `\b` + text loses the text in Chrome.

**Decision.** Keep the tap as Rustkey's base: it types everywhere, under any input source. Ship an optional input source, `RustkeyInputMethod.app` (bundle `dev.rustkey.inputmethod.Rustkey`, inside `Rustkey.app/Contents/Library/Input Methods/`). While it is selected, Rustkey is in Vietnamese, Secure Input is off and the frontmost app is a listed browser, the input method handles the key with one `insertText(_:replacementRange:)`, and the tap lets the key through. Both sides decide with `InputRoute.decide`.

- No marked text, ever: that brings back the composition underline §2.2 rejected.
- The input method reads only `selectedRange()`, never field text (constitution §III).
- Settings stay in Rustkey (`dev.rustkey.app` defaults, `dev.rustkey.settingsChanged` notification); the input method never writes them.
- An app joins the browser list only after a check by hand. Google Docs reports a one-letter buffer, so a longer change passes the key through and ends the word.

**Rejected.** Making the input method the only path (Vietnamese-only, menu in the input menu): it dropped VI/EN, per-app languages and typing under ABC, which 0.4.7 users rely on.

**Amended 2026-12-13** (`docs/sdlc/changes/2026-12-13-m-webkit-app-typing.md`). Apps built on the system WebKit (Tauri) join the input method's apps without a hand check per app: one whose executable has a load command for `/System/Library/Frameworks/WebKit.framework/`, read once per bundle ID (`InputRoute.isWebKitApp`), `com.apple.*` excluded. WebKit handles a text event posted right after a Backspace before the Backspace, so the tap lost marks there; on the tap these apps wait 15 ms after the backspaces (`InjectionStrategy.pauseBeforeText`).
