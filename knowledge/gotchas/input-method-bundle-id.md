---
type: gotcha
title: Input method bundle ID and enabling
description: The ID needs text after .inputmethod.; TISEnableInputSource does not add it to the menu
---

# Input method bundle ID and enabling

- The bundle ID must contain `.inputmethod.` followed by more text. `dev.rustkey.inputmethod` registers without an error but is never listed; `dev.rustkey.inputmethod.Rustkey` is. Keep `TISInputSourceID` and `InputMethodConnectionName` in step with it.
- `TISRegisterInputSource` and `TISEnableInputSource` return `noErr`, yet the source stays disabled and absent from the input menu (Apple's own VNI too) until the user adds it in System Settings → Keyboard → Text Input → Edit…, or logs out and in. Tell the user to add it; never rely on enabling or selecting it in code.
- The input menu caches the source's icon until the user logs out; re-registering, restarting the input method or switching sources doesn't refresh it. The icon is fixed per source: a language shown in it can't follow Rustkey's VI/EN, so it shows the neutral RK mark (a template, 16 and 32 px).
- A malformed `Info.plist` in `~/Library/Input Methods` can break the system's input-source list; restore a built copy rather than editing it in place.
- After replacing the bundle, stop the running copy (`InputMethodInstall.stopRunningCopy`) so the next key loads the new one.
