# Settings window opens empty

## Why

**Request (verbatim):** "settings is empty"

The Settings window opens as a title bar with no content: the language and tone-style pickers are invisible. A probe of the controller built from the shipped code reports the window at 1×32 pt and its content at 1×0 pt, while the SwiftUI form's fitting size is 380×242.5 pt.

**The user's words:** reported that Settings is empty.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Size the window from the hosting view's fitting size after layout, with 380×240 as the fallback when the fitting size is empty | A fixed content size; `preferredContentSize` | The form already computes its height (242.5 pt), so the fitting size stays right when the form changes; the width is pinned by the view's frame, and the fallback keeps the window usable if the fit is ever zero |

**Bug:** proof: `NSWindow(contentViewController:)` leaves the window at 1×32 pt (probe: `frame 1×32`, `content 1×0`, `fitting 380×242.5`). Root cause: the window does not adopt the SwiftUI view's fitting size, and no code sets a content size.

## Acceptance criteria

- **AC-001** prd.md §7.4: Given the Settings window controller is built, then its window's content area is at least 360×180 pt, so the form's controls are not clipped to an empty window.
- **AC-002** prd.md §7.4: Given the app is running, choosing Settings from the menu bar shows the Language and Style pickers in a normally sized window.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `macos/Tests/SettingsWindowTests.swift` › `main` | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/SettingsView.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-settings-tests && /tmp/rustkey-settings-tests` |
| AC-002 | manual | no harness draws the window on screen: `make app` is run and Settings is opened from the menu bar |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — `docs/sdlc/design-system.md` now records how the Settings window gets its size; README unchanged because no behaviour or privacy claim beyond this bug changed
- [x] The change's record links the PRD section it implements — AC-001 and AC-002 cite prd.md §7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — after the rebuilt app was relaunched, Settings opened with the Language and Style controls (user-confirmed)

## Must never break

- The Settings pickers still change the language and tone style, and both still persist.
- The menu bar, event tap, FFI and engine tests still pass.
- The Settings window is still created once and reused, and remains closable.

## Failure modes

- A future form change makes the fitting size empty → the 380×240 fallback keeps the window usable rather than empty.
- The window is opened repeatedly → the same controller is reused (`isReleasedWhenClosed = false`).

## Out of scope

- Restyling the Settings form, the menu bar, and per-app mode memory.

## Review

- **Recommended and chosen:** none, because no trigger fired: public surface none, one source file, low risk; chosen by the trigger list.
- **Verdicts:** none ran.
- **Fixed:** none.
- **Tickets:** none.
- **Drift and manual checks:** no Deviations. AC-002 is manual: after the rebuilt app was relaunched, Settings opened with the Language and Style controls (user-confirmed); AC-001's window-size test fails before the fix and passes after.
- **Lessons filed:** None.

