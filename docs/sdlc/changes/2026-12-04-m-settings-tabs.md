# Settings window uses toolbar tabs

## Why

**Request (verbatim):** "redesign settings window", then, choosing between toolbar tabs, a sidebar, a tidied single page or their own design: "Toolbar tabs". The window was one 380 pt grouped form holding five sections (Input, Switch language with, Tone, Menu bar, Learned words), long enough to scroll and unlike the settings windows of other Mac apps. prd.md §7.4 names the Settings window and what it holds; the standard macOS layout (Safari, Mail) is a row of toolbar tabs, one short pane each.

## Decisions

| Decision | Chosen | Ruled out | Why |
|---|---|---|---|
| How the tabs are built | `NSTabViewController` with `tabStyle = .toolbar` in the existing `NSWindow`, `toolbarStyle = .preference`, each tab an `NSHostingController` of a SwiftUI `Form` (grouped) | SwiftUI's `Settings` scene; a SwiftUI `TabView` | The app runs on AppKit's lifecycle (`main.swift`), so there is no SwiftUI `App` to hold a `Settings` scene; a `TabView` draws in-content tabs, not toolbar tabs |
| Tabs and their contents | **General**: default language and its footer, "Show the Rustkey mark". **Typing**: tone style. **Shortcuts**: Option+Z, Globe (fn) key and the Globe note. **Learned Words**: the count, Clear and the privacy footer | Keeping a "Menu bar" tab of one toggle | Four short panes, each named for what the user comes to change. Every existing control and footer stays, with the same text and bindings |
| Tab icons | SF Symbols `gearshape`, `keyboard`, `command`, `book` | Custom images | The design system allows SF Symbols only |
| Window size | Width stays 380 pt; the height follows the selected pane's fitting height, keeping the window's top edge in place | One height for every tab | No pane scrolls or shows empty space; the title bar does not jump |
| Window title | The selected tab's name, as `NSTabViewController` sets it | "Rustkey Settings" on every tab | Standard behaviour for toolbar-tab settings windows |

## Acceptance criteria

- **AC-001** prd.md §7.4: The Settings window shows toolbar tabs in the preference style, in this order: General, Typing, Shortcuts, Learned Words, each with its SF Symbol (`gearshape`, `keyboard`, `command`, `book`). Selecting a tab makes it the window title, keeps the window 380 pt wide and sizes its height to that pane's content, so panes of different length give different heights.
- **AC-002** manual, prd.md §7.4: Each pane holds the controls named in the Decisions table, with the same labels, footers and behaviour as before (default language, tone style, both shortcuts, the mark toggle, the learned-word count and Clear), and none scrolls.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-settings-tests && /tmp/rustkey-settings-tests` |
| AC-002 | manual | What a pane shows is SwiftUI layout a headless test cannot read; checked by reading the panes in review and by opening Settings on this Mac |

## Must never break

- Every setting keeps its stored key and effect: default language, tone style, both shortcuts, the mark toggle, and Clear on learned words.
- The menu's "Settings…" opens the window in front, and closing it does not quit the app.
- System font, semantic colors and system controls only (design system).

## Out of scope

- New settings, and any change to what a setting does.
- Remembering the last selected tab across launches.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Settings paragraph names the four tabs; design-system.md describes the toolbar tabs, their SF Symbols and the pane sizing
- [x] The change's record links the PRD section it implements — AC-001 and AC-002 cite prd.md §7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the real window opened on the Intel Mac and was captured per tab with `screencapture` (`.sdlc/.work/ui/2026-12-04-m-settings-tabs/real-*.png`): standard toolbar tabs, each pane fully shown, 380 pt wide

## Review

- **Fired and ran:** UI review, because the diff touches `areas.ui` (`macos/Sources/**`). Code review and security review did not fire: low risk, no public surface, one source file. It ran without asking, as low risk allows.
- **Verdict:** ui-reviewer r1 → `.sdlc/.work/findings/2026-12-04-m-settings-tabs/ui-reviewer-r1.md` → PASS (no high, one medium, two low). AC-002 was checked by reading: every control, label, footer and binding matches the old form. The only text dropped is the "Input" and "Learned words" section headers, which the tab names replace.
- **Proposed design-system change, put to the owner:** M-1 proposes a rule, "a section gets a header only when the tab name doesn't already name it". The code already follows it, so only `design-system.md` would change.
- **Tickets:**
  - The window resizes on a tab switch without animating. Mail and Safari animate this. The reviewer left it unconfirmed.
  - No light-mode capture was taken. The code uses only system controls and semantic styles.
- **Drift:** none.
- **Lessons filed:** none.
