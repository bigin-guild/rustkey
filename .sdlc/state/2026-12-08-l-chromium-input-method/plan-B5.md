# Part plan: 2026-12-08-l-chromium-input-method B5

**Record:** `docs/sdlc/changes/2026-12-08-l-chromium-input-method.md` · **Backlog:** [backlog.md](backlog.md)

Two install gaps the live checks found: a copy of the same version is never repaired, and after a downgrade to 0.4.7 both the input method and 0.4.7's tap would type in Chrome.

## Tasks

1. **Same-version reinstall** — AC-019
   - Files: `macos/Sources/System/InputMethodInstall.swift`, `macos/Tests/InputMethodInstallTests.swift`
   - Test first: same version and same contents kept; same version and other contents copied; newer with other contents kept.
   - Then: `install` keeps a same-version copy only when `FileManager.contentsEqual` says the bundles match.

2. **The version check** — AC-020
   - Files: `macos/Sources/Input/InputRoute.swift`, `macos/Tests/InputRouteTests.swift`
   - Test first: no Rustkey, same, newer, older (0.4.7), numeric order, one older among several, an unreadable version, no own version.
   - Then: `InputRoute.rustkeyCompatible(ownVersion:runningVersions:)`.

3. **Pass-through beside an older Rustkey** — AC-021
   - Files: `macos/InputMethod/InputKeyHandler.swift`, `macos/InputMethod/InputController.swift`, `macos/Tests/InputControllerTests.swift`
   - Test first: with `allowed` false a browser key inserts nothing, returns false and ends the word.
   - Then: the handler's `allowed` closure; the input method reads running Rustkey versions at start and on app launch or quit, never per key.

4. **Docs** — README's Uninstall notes downgrades; `docs/sdlc/todo.md` gets the Settings button.
