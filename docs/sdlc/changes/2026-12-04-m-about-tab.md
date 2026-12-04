# Settings has an About tab

## Why

**Request (verbatim):** "add about tab in settings". Rustkey is a menu-bar app with no main window or app menu, so it has no standard About panel. Settings is the one place a user can see which version they run, its license and where its source lives. prd.md §7.4 names the Settings window.

## Decisions

| Decision | Chosen | Ruled out | Why |
|---|---|---|---|
| Where About goes | A fifth toolbar tab, "About", last, SF Symbol `info.circle` | A menu item opening `NSApp.orderFrontStandardAboutPanel` | The request names a Settings tab; toolbar-tab settings windows put About last |
| What it shows | The app icon (64 pt), "Rustkey", "Version 0.1.0 (1)" from the bundle, the line "Vietnamese Telex input for macOS"; then License "GNU GPL v3.0" and Source code, a link to https://github.com/bigin-io/rustkey | Credits, a privacy statement, an update check | Version, license and source are what an About pane answers; an update check would be a network connection (constitution §III) |
| The app icon | Shown, as `NSApp.applicationIconImage`; one new design-system exception | Text only | The owner chose it (2026-12-04) |
| The source link | Opens in the default browser through SwiftUI's `Link` | — | The app itself opens no connection (constitution §III) |
| Version without a bundle | "Version unknown" when the bundle has no version; "Version 0.1.0" without a build number | — | The shell's tests run outside the app bundle |

## Acceptance criteria

- **AC-001** prd.md §7.4: Settings has a fifth tab, "About", after Learned Words, with the SF Symbol `info.circle`; like the other tabs it keeps the window 380 pt wide and sizes the window to its pane.
- **AC-002** The About tab shows the version as "Version <short version> (<build>)" from the app's bundle, "Version <short version>" without a build number, and "Version unknown" without either.
- **AC-003** The About tab names the license "GNU GPL v3.0" and links "Source code" to https://github.com/bigin-io/rustkey.
- **AC-004** manual: the pane shows the app icon, "Rustkey", the version and the one-line description centred above the License and Source code rows; clicking the link opens the repository in the default browser.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-settings-tests && /tmp/rustkey-settings-tests` |
| AC-002 | macos/Tests/SettingsWindowTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-settings-tests && /tmp/rustkey-settings-tests` |
| AC-003 | macos/Tests/SettingsWindowTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-settings-tests && /tmp/rustkey-settings-tests` |
| AC-004 | manual | SwiftUI layout a headless test cannot read; checked by opening Settings in the built app |

## Must never break

- The four existing tabs keep their order, symbols, contents and sizing.
- Settings is still built only when opened, and a reopened window keeps its last tab and place.
- The app opens no network connection; only the browser does, when the user clicks the link.

## Out of scope

- Credits or third-party notices in the pane (they stay in `ATTRIBUTION.md`).
- An update check.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Settings paragraph names five tabs and About; design-system.md adds the About tab, its symbol and the app-icon exception; the privacy claims are unchanged
- [x] The change's record links the PRD section it implements — AC-001 cites prd.md §7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — opened Settings → About in the built app through the real menu and captured it (dark mode)

## Review

- **Fired and ran:** UI review, because the diff touches `areas.ui` (`macos/Sources/**`). It ran without asking, as low risk allows. Code review and security review did not fire: low risk, no public surface, one source file.
- **Verdict:** ui-reviewer r1 → `.sdlc/.work/findings/2026-12-04-m-about-tab/ui-reviewer-r1.md` → PASS: no high or medium findings, four low, none a bug in this change.
- **AC-004 (manual):** checked on a screenshot of the built app, in dark mode, at 380 × 354 pt. It shows the icon, "Rustkey", "Version 0.1.0 (1)" and the description centred, with the License and Source code rows below them. All five tabs fit the toolbar. The link was not clicked; SwiftUI's `Link` hands the URL to the system, which opens the default browser.
- **Tickets:**
  - **UI-L1:** have VoiceOver read the three header lines as one item (`.accessibilityElement(children: .combine)`).
  - **UI-L2:** an empty version or build string in Info.plist would show "Version " or "Version 0.1.0 ()". The shipped Info.plist sets both.
  - **UI-L3:** optionally, the README's privacy section could mention that the Source code link opens in the browser.
  - **UI-L4:** no test checks that the pane renders the license and the link; AC-004 covers it by hand.
- **Drift:** none.
- **Lessons filed:** none.
