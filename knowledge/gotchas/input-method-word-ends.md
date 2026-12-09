---
type: gotcha
title: What ends a word in the input method
description: The input method sees only keys, never clicks; it ends words by caret continuity, and vietkey_reset clears the sentence capital
---

# What ends a word in the input method

- The input method (`macos/InputMethod/`) runs its own engine in its own process and receives only keyDown. The tap's click reset (`EventTapManager`) never reaches it, and neither does a drag, a paste or a Services insert. A word held across one of those makes the next key replace letters at the new caret.
- So `InputKeyHandler` ends a word by caret continuity: it predicts where the caret should be after each key (+1 for a typed character, −1 for Backspace, the insert's end after a replacement). It resets when the caret is anywhere else. Don't add per-event resets: that patches one event type at a time.
- Google Docs reports the same caret at every key. A caret that hasn't moved since the word began continues the word; once the word's keys have moved it, the allowance ends, so a click back to the previous key's position still ends the word.
- `vietkey_reset()` also clears the pending sentence capital. On a key the engine passes and that has already ended the word (Return, Escape, an arrow, a shortcut), only forget the predicted caret; don't reset the engine.
- AppKit gives arrow and function keys characters at U+F700 and up. They type nothing, so they never count as a typed character.
