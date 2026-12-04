# Frontmost app tracking

Symptom: the menu bar says `EN` while the user types in TextEdit, or the mode flips when Settings opens; a held Option+Z types `Ω` after toggling.

Cause: `NSWorkspace` reports every activation, including the app's own Settings window (`dev.rustkey.app`), so a mode observer that trusts every bundle ID switches away from the app the user was typing in. Separately, the event tap receives autorepeat key-downs; consuming only the first press leaks the repeats to the focused app.

Fix: compare the reported bundle ID with `Bundle.main.bundleIdentifier` and keep the previous app (`AppState.frontmostChanged`); the tap still tracks the real frontmost app for injection. For the shortcut, consume every matching event and gate only the action on `ModeShortcut.toggles(autorepeat:)`.

How to detect: focus an app, open Settings, and switch back — the status title must not change; hold Option+Z — it must toggle once and leak nothing.
