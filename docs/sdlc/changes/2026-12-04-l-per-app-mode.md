# Per-app mode memory and the Option+Z shortcut

## Why

**Request (verbatim):** "Per-app VI/EN mode memory and the Option+Z shortcut (prd.md §6.1 mechanism 3, §7.3): remember the mode per bundle ID, default English for terminals, IDEs and Adobe apps, switch automatically when the frontmost app changes, toggle the current app's mode with Option+Z, and reflect it in the menu bar. Builds on the shipped menu bar, AppState and FFI mode."

Typing English in Terminal or an IDE still needs a manual switch, and the language is global, so one app's choice leaks into another. This change makes the language a property of the frontmost app: terminals, IDEs and Adobe apps start in English, any app the user switches is remembered, and Option+Z flips the current app. It is prd.md §6.1 mechanism 3's mode memory; the per-app exclusion list and shortcut are no longer Settings items.

**The user's words:** chose the per-app mode + shortcut as the next feature.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A per-app map (`rustkey.appModes`) over a global default (`rustkey.inputMode`) kept as the fallback for apps without a remembered mode | Replacing the global key | The old key is what the shipped settings and tests use; keeping it as the fallback migrates with no data loss and keeps `AppState.setMode` with no bundle ID meaningful (it sets the default) |
| A built-in exclusion list of terminals, IDEs and Adobe apps that starts those apps in English, overridable by a remembered choice | A hard "always English" override | prd.md §7.3 calls it an exclusion list, but a hard override would make the per-app memory lie for exactly the apps users switch most; a remembered choice wins |
| The menu-bar language choice and Option+Z apply to the frontmost app and remember it; Settings' language control becomes "Default language" for apps without a memory | Settings changing a global mode only | Two controls with different scopes are honest: the menu bar is where you are, Settings is where you have not been |
| Option+Z handled in the existing event tap (plain Option only, no Shift/Control/Command), resetting the word first | A Carbon `RegisterEventHotKey` | The tap is already running and required for Accessibility; the check is a small pure matcher, testable without the GUI, and the word is dropped like any chord |
| The frontmost bundle ID reaches `AppState` through the tap's existing `NSWorkspace` observer, so `AppState` stays free of AppKit | `AppState` observing `NSWorkspace` itself | Keeps `AppState` compilable in the shipped shell tests and in the new model tests; the tap already tracks the same app for injection |

**Bug:** not a bug.

**Proposals not asked for:** none. A Settings editor for the exclusion list, games, a configurable shortcut and per-app tone style are out of scope.

## Acceptance criteria

- **AC-001** prd.md §7.3: Given no remembered mode, a terminal or IDE bundle ID (`com.apple.Terminal`, `com.microsoft.VSCode`, `com.adobe.Photoshop`, `com.jetbrains.intellij`, `com.todesktop.*`) resolves to English, while other bundle IDs (`com.apple.TextEdit`, `com.google.Chrome`) resolve to the default language.
- **AC-002** prd.md §6.1 mechanism 3: Given a mode chosen for a bundle ID, then it is remembered and survives a new `AppModes` on the same defaults, overriding the exclusion default.
- **AC-003** prd.md §7.4: Given the default language is changed, then apps without a remembered mode and outside the exclusion list follow it, while a remembered mode and an exclusion default stand.
- **AC-004** prd.md §6.1 mechanism 3: Given a key event, then only plain Option+Z matches the shortcut (not with Shift, Control or Command, and not another key), and it toggles the current app's mode.
- **AC-005** prd.md §6.1, §7.3: Given the frontmost app changes or the mode toggles, then the mode is applied to the FFI: English passes every key through, Vietnamese transforms (`vieejt` → `việt`), and the remembered mode returns when the app is frontmost again.
- **AC-006** prd.md §7.4 manual: Given the built app, switching between Terminal and TextEdit changes the menu-bar title, and Option+Z flips it and the typing language.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `macos/Tests/AppModesTests.swift` › `defaultsFailures` | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AppModesTests.swift -L rust/target/release -lrustkey_ffi -framework CoreGraphics -o /tmp/rustkey-app-mode-tests && /tmp/rustkey-app-mode-tests` |
| AC-002 | `macos/Tests/AppModesTests.swift` › `memoryFailures` | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AppModesTests.swift -L rust/target/release -lrustkey_ffi -framework CoreGraphics -o /tmp/rustkey-app-mode-tests && /tmp/rustkey-app-mode-tests` |
| AC-003 | `macos/Tests/AppModesTests.swift` › `memoryFailures` | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AppModesTests.swift -L rust/target/release -lrustkey_ffi -framework CoreGraphics -o /tmp/rustkey-app-mode-tests && /tmp/rustkey-app-mode-tests` |
| AC-004 | `macos/Tests/AppModesTests.swift` › `shortcutFailures` | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AppModesTests.swift -L rust/target/release -lrustkey_ffi -framework CoreGraphics -o /tmp/rustkey-app-mode-tests && /tmp/rustkey-app-mode-tests` |
| AC-005 | `macos/Tests/AppModesTests.swift` › `applyFailures` | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AppModesTests.swift -L rust/target/release -lrustkey_ffi -framework CoreGraphics -o /tmp/rustkey-app-mode-tests && /tmp/rustkey-app-mode-tests` |
| AC-006 | manual | needs a GUI and Accessibility: `make app` is run, focus Terminal and TextEdit, and press Option+Z |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's menu-bar section, the privacy line (per-app bundle IDs), and the design system's per-app mode components
- [x] The change's record links the PRD section it implements — AC-001/AC-002/AC-004/AC-005 cite prd.md §6.1 mechanism 3 and §7.3; AC-003/AC-006 cite §7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the rebuilt app was relaunched; Terminal showed EN, TextEdit VI, and Option+Z flipped and remembered the current app (user-confirmed)

## Must never break

- English mode still passes every key untouched; Secure Input still passes and drops the word; no typed text is stored (only bundle-ID → mode strings).
- The menu bar title and accessibility label follow the mode through the shipped `$mode` subscription.
- The shipped shell tests (status title, secure notice, persistence) still compile and pass with the new `AppState` semantics (no bundle ID = default mode).
- The event tap's marker, pacing and word reset are unchanged; Option+Z is consumed only when it matches exactly.
- The key-decision path stays under 1 ms; switching mode still clears the word.

## Failure modes

- A bundle ID is nil (an app without one) → the default language applies; the menu-bar toggle sets the default.
- The exclusion list misfires for an app the user writes Vietnamese in → choosing VI there remembers an override that wins from then on.
- Option+Z collides with an app's own shortcut → the tap consumes it system-wide; the PRD chose it, and it is the only shortcut this change installs.
- A corrupt per-app or default value → falls back to Vietnamese.

## Out of scope

- A Settings editor for the exclusion list, a configurable shortcut, games, per-app tone style, and a menu-bar item naming the frontmost app.
- Remembering the mode for apps without a bundle ID.

## Review

- **Recommended and chosen:** code and UI, because L always runs code, `## Public Surface` is none but six source files changed, and the diff touches `areas.ui` (`macos/Sources/**`); chosen by the trigger list (L).
- **Verdicts:** code-reviewer r1 → `.sdlc/.work/findings/2026-12-04-l-per-app-mode/code-reviewer-r1.md` → FAIL (H1 high; M1, M2, L1–L3 low; F1); r2 → `code-reviewer-r2.md` → PASS (no high; the R2-1–R2-3 medium test gaps fixed). ui-reviewer r1 → `ui-reviewer-r1.md` → PASS (U-1–U-3 mediums and U-4 low fixed).
- **Fixed:** H1 every matching Option+Z event is consumed and only a non-autorepeat press toggles (`ModeShortcut.action`, tested); M1 `AppState` ignores its own bundle ID, so opening Settings does not change the mode or remember one for Rustkey (tested); M2 the shortcut passes through under Secure Input (`action` gates on `secure`); L1 the per-app map decodes entry by entry (a corrupt value is ignored; tested); L2 `bundleID` is no longer `@Published`; L3 the test-lock hash is the intended first-red hash, covered by the recorded `test-change` deviations and `red --at 63fd0cd`; F1 the `AppModes` comment is a `//`; R2-1 the corrupt-map test seeds a good entry that differs from its exclusion default; R2-2 the consume/pass/toggle decisions are tested; R2-3 the default-language apply branch is tested; UI U-1 the Settings picker has a scope footer; U-3 the design system records per-app mode; U-4 the menu shows the Option+Z hint; R2-F3 the design system no longer names a fixed height.
- **Tickets:** none.
- **Drift and manual checks:** the Deviations list the two `test-change` entries (`AppModesTests.swift`), `scripts/build.sh` (the new file in the swiftc list) and `MenuBar.swift` (the Option+Z hint). The change file's failure-mode wording on a corrupt per-app value is superseded: a corrupt entry is ignored so the app's default applies, while a corrupt default falls back to Vietnamese. AC-006 is manual: the rebuilt app was relaunched, Terminal showed EN, TextEdit VI, and Option+Z flipped and remembered the current app (user-confirmed).
- **Lessons filed:** [frontmost app tracking](../../../knowledge/gotchas/frontmost-app-tracking.md); [recurring defects](../recurring-defects.md) — the app's own bundle ID in the frontmost observer, and an event-tap shortcut that leaks autorepeats.

