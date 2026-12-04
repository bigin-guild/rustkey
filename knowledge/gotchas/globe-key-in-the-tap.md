# The Globe (fn) key in the event tap

Symptom: a Globe chord switches the language on release, for example fn+brightness, fn+volume, a Touch Bar key or fn+click.

Cause: Globe arrives as `flagsChanged`, keycode 63 with `maskSecondaryFn`. Many fn chords don't send a `keyDown`: media and brightness keys are system-defined events (type 14, `NX_SYSDEFINED`, which `CGEventType` has no case for), and clicks are mouse events. A tap that listens only to `keyDown` sees nothing in between, so the release looks like a lone tap. Arrows and F-keys also carry `maskSecondaryFn` on their `keyDown` even without fn, so that flag alone never means Globe.

Fix: the tap mask includes system-defined and mouse-down events (`EventTapInput`), and any of them interrupts the hold. A tap must also be released within 0.5 s, and the Globe state resets whenever the tap is disabled. Globe events are always passed through: the system handles Globe's own action below the tap, so the user sets "Press 🌐 key to" → Do Nothing.

How to detect: hold fn and press a brightness key, or click, then release. The language must not change.
