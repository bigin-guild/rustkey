# Settings lists the apps with a remembered language

## Why

**Request (verbatim):** "also check other vedicts to check which features functions should we included in this first version too." — the user chose "Per-app modes list" for the first version.

Rustkey remembers the language chosen for each app, but nothing shows those choices. A user who once switched Chrome to English can't see why Chrome keeps starting in English, and the only way to undo a choice is to bring the app forward and switch again. This lists every remembered app in Settings, where its language can be changed or forgotten.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| General gets a "Remembered apps" row with the count and an "Edit…" button; the list opens in a sheet | A sixth tab; the list inline in General | Six toolbar tabs overflow the 380 pt window; a list in a pane that never scrolls would grow the window without bound. A sheet scrolls on its own |
| Each sheet row: the app's name (its bundle ID when the app isn't installed), a VI/EN picker, and a Forget button; the sheet's footer has Forget All and Done | Editing bundle IDs by hand; adding apps from the sheet | Choosing a language with an app in front already adds it; the list is for reviewing and undoing |
| Forgetting an app returns it to its default: English for terminals, IDEs and Adobe apps, else the default language; applied at once when that app is in front | Storing the default explicitly | Matches what a never-chosen app does |
| The model (`AppState.rememberedApps`) holds bundle IDs and modes; names are looked up only when the sheet shows them | Resolving names in `AppState` | Settings is built only when opened (Constitution); `AppState` stays free of app lookups |

## Acceptance criteria

- **AC-001** Given remembered choices for two apps, then `rememberedApps` lists both with their modes, and the sheet's rows are sorted by app name, with the bundle ID standing in for an app that isn't installed.
- **AC-002** Given an app in the list, when its language is changed there, then the choice is stored, and if that app is in front the new mode reaches the engine at once.
- **AC-003** Given a remembered app, when it is forgotten, then it leaves the list and returns to its default (Terminal to English, TextEdit to the default language), applied at once if it is in front.
- **AC-004** Given several remembered apps, when Forget All is chosen, then the list is empty and the default language is unchanged.
- **AC-005** Given an app in front, when its language is chosen from the menu or a shortcut, then the list shows it with that language.
- **AC-006** Given a count of remembered apps, then the General row reads "None", "1 app" or "N apps", and Edit… is disabled at none.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/AppListTests.swift › listsRememberedApps | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/AppListTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/app-list-tests && rust/target/app-list-tests` |
| AC-002 | macos/Tests/AppListTests.swift › changesAnAppsLanguage | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/AppListTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/app-list-tests && rust/target/app-list-tests` |
| AC-003 | macos/Tests/AppListTests.swift › forgetsAnApp | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/AppListTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/app-list-tests && rust/target/app-list-tests` |
| AC-004 | macos/Tests/AppListTests.swift › forgetsAllApps | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/AppListTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/app-list-tests && rust/target/app-list-tests` |
| AC-005 | macos/Tests/AppListTests.swift › menuChoiceReachesTheList | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/AppListTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/app-list-tests && rust/target/app-list-tests` |
| AC-006 | macos/Tests/AppListTests.swift › summaryCopy | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/AppListTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o rust/target/app-list-tests && rust/target/app-list-tests` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README "Menu bar and Settings"; design-system.md General's sections and the per-app mode line
- [x] The change's record links the PRD section it implements — [prd.md §7.3](../prd.md#73-appprofilesswift) (AppProfiles) and §7.4 MenuBar + Settings
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — partly: the sheet with four apps (one not installed), its empty state and the General row were rendered off-screen from the real views and checked by eye; `make app` builds. Not clicked in the running app, since a second copy would quit or replace the Rustkey running on this Mac

## Review

- **Recommended and chosen:** UI (the diff touches `macos/Sources`); chosen by the trigger list, not asked (low risk). Code and security did not fire (no public surface).
- **Verdicts:** UI → `.sdlc/.work/findings/2026-12-05-m-app-modes-list/ui-reviewer-r1.md` → PASS
- **Fixed:** U1 (Escape didn't close the sheet): the sheet's window closes on Escape as on Done; U2 (no key window left Edit… doing nothing): the sheet attaches to the Settings window, key or not; U3 (every redraw re-read each app's name from disk): `AppNames` looks each up once; tests for all three in `AppListTests.swift`; U7 a no-op modifier removed; U9 a comment; U10 design-system lines
- **Tickets:** U4 — Forget All has no confirmation (as Learned Words' Clear); U5 — two apps with the same name read alike, the bundle ID only in the tooltip; U6 — the gap under the sheet's title is larger than between rows; U8 — the list is sorted in the model and again by name in the view
- **Drift and manual checks:** deviations for the AppKit sheet (no SwiftUI macros in the Command Line Tools) and two test changes (each re-red at Base); rendered by hand, not clicked (see Definition of Done)

## Must never break

- Remembered choices made before this change still apply (the `rustkey.appModes` key and its format are unchanged).
- Our own Settings window in front never changes the typing mode.
- Every Settings pane still fits without scrolling (`SettingsWindowTests`).

## Failure modes

- An app that was uninstalled → its row shows the bundle ID and can still be forgotten.

## Out of scope

- Adding an app from the sheet, and listing the built-in English defaults.
