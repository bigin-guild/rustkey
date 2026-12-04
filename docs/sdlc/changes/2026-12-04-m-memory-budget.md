# Settings is built when opened, and the memory budget fits macOS

## Why

**Request (verbatim):** "work on memory budget, because the settings window has changed, we need to measure on this machine". The Intel check measured Rustkey at 22 MB against constitution §IV's "process RAM under 10 MB" (`2026-12-04-s-universal-build.md`, Memory). prd.md §1.3 sets the RAM goal.

Measured on this Mac (Apple Silicon, macOS 27.2.1, `footprint <pid>`, physical footprint, at `d366f21`):

| State | Footprint |
|---|---|
| A bare AppKit menu-bar app: one status item, no Rustkey code | 11 MB |
| Rustkey, idle after launch | 31 MB (20 MB of it small malloc) |
| Rustkey with Settings built on first open, idle after launch | 13–14 MB |
| … Settings open, all four tabs visited | 37 MB |
| … after Settings closed and its window released | 34–35 MB, steady over three open/close cycles |

The Settings window, four SwiftUI panes, is built in `applicationDidFinishLaunching` whether or not anyone opens it, which costs about 18 MB. The engine and the tap add about 2 MB over the bare app. Once a window has been shown, AppKit and SwiftUI keep their caches in the process: releasing the window frees its objects (`heap` shows none left) but gives back only about 2 MB, and `malloc_zone_pressure_relief` changes nothing. A bare menu-bar app is already over 10 MB, so §IV's number can't be met by any code in Rustkey.

## Decisions

| Decision | Chosen | Ruled out | Why |
|---|---|---|---|
| How to cut the footprint | Build the Settings window on the first "Settings…" and release it when it closes | Settings in a helper process; rewriting the panes in AppKit | The owner chose it (2026-12-04). A helper process would keep the app near 13 MB even after Settings, but settings, learned words and the mode would have to cross processes. |
| The budget | §IV: physical footprint under 15 MB while idle in the menu bar and while typing; the Settings window, once shown, is excluded | Under 12 MB; keeping 10 MB as a recorded gap | The owner chose it (2026-12-04). 10 MB is below a bare menu-bar app on macOS 27. |
| Where the laziness lives | `SettingsPresenter` in `SettingsView.swift`, holding the controller only while it is needed | Code in `AppDelegate` | The shell's tests compile files without `main.swift`, so the build-on-open and release-on-close behaviour is testable only outside the delegate. |
| Close, then "Settings…" again before the release runs | The release keeps a window that is visible again | Always dropping it | Dropping a visible window would close Settings under the user. |

## Acceptance criteria

- **AC-001** prd.md §1.3: Before "Settings…" is first chosen, no Settings window exists.
- **AC-002** prd.md §7.4: "Settings…" builds the window and brings it to the front; choosing it again while the window is open brings that same window forward instead of building a second one.
- **AC-003** prd.md §1.3: Closing Settings frees the window and everything it holds; the next "Settings…" builds a new one, which opens.
- **AC-004** manual, prd.md §1.3: On this Mac, the built app's physical footprint is under 15 MB idle in the menu bar after launch, and after typing a paragraph of Vietnamese and English in TextEdit.
- **AC-005** manual: constitution §IV and prd.md §1.3 state the 15 MB budget, when it applies and that Settings, once shown, is excluded.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-settings-tests && /tmp/rustkey-settings-tests` |
| AC-002 | macos/Tests/SettingsWindowTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-settings-tests && /tmp/rustkey-settings-tests` |
| AC-003 | macos/Tests/SettingsWindowTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-settings-tests && /tmp/rustkey-settings-tests` |
| AC-004 | manual | The footprint of the real, signed app with Accessibility granted and keys typed by hand; `footprint $(pgrep -x Rustkey)` after `make app` and a relaunch, numbers recorded in Review |
| AC-005 | manual | Documents; checked by reading them in Review |

## Must never break

- The Settings window keeps its toolbar tabs, titles, widths and pane heights (the existing `SettingsWindowTests` cases).
- "Settings…" opens the window in front, and closing it does not quit the app.
- A setting changed in Settings keeps its effect after the window is released: the state lives in `AppState`, not in the window.

## Out of scope

- Getting the footprint back down after Settings has been shown (it would need a helper process).
- Intel measurements; the Intel Mac re-measures with its next hand check.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — constitution §IV (v1.3.0) and prd.md §1.3 and §5.1 state the 15 MB budget; README states no RAM figure
- [x] The change's record links the PRD section it implements — AC-001 to AC-004 cite prd.md §1.3 and §7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the owner typed a paragraph in TextEdit on the rebuilt app (14 MB after); Settings opened, closed and reopened through the real menu

## Review

- **Fired and ran:** UI review, because the diff touches `areas.ui` (`macos/Sources/**`). It ran without asking, as low risk allows. Code review and security review did not fire: low risk, no public surface, two source files.
- **Verdict:** ui-reviewer r1 → `.sdlc/.work/findings/2026-12-04-m-memory-budget/ui-reviewer-r1.md` → PASS: no high, two medium, five low.
- **Fixed in this change (test first):**
  - **U1 (medium):** a reopened Settings window opened on General at the default spot, where the kept window had remembered both. `SettingsPresenter` now keeps the last tab and top-left corner in memory and applies them to the rebuilt window. They are not kept across launches, as before.
  - **U2 (medium):** a test now covers "Settings…" chosen again before the release runs.
  - **U4 (low):** the test waits until the release has run, with a timeout, instead of a fixed 0.2 s.
  - **U6 (low):** constitution §IV names "the 1 ms budget" in the pacing and measurement bullets, and the memory bullet moved below them.
  - **U7 (low):** the doc comment says the saving comes from building the window on open.
- **Checked, no change:**
  - **U5 (unconfirmed):** the real window opens near the screen's centre (x 710 of 1920, 380 pt wide), so there is nothing to fix.
  - **U3 (low):** whether the window comes to the front is left to the hand check, since an accessory test process may not become active.
- **Manual ACs:**
  - **AC-004:** measured with `footprint` on the rebuilt, signed app with Accessibility on. It used 13–14 MB idle after launch, and 14 MB after the owner typed a paragraph of Vietnamese and English in TextEdit. For comparison it used 33 MB with Settings open and 32 MB after Settings closed; that state is excluded.
  - **AC-005:** checked by reading constitution §IV (lines 32–35) and prd.md §1.3 and §5.1.
- **Proposed design-system change, put to the owner:** say under Layout that Settings reopens on its last tab and position within a session.
- **Drift:** the test file changed after the red step (U1, U2, U4). It is logged as a deviation and re-proven failing at `d366f21`.
- **Lessons filed:** [knowledge/gotchas/menu-bar-app-memory.md](../../../knowledge/gotchas/menu-bar-app-memory.md)
