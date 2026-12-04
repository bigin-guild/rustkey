# Visible permission failure

## Why

**Request (verbatim):** "Silent permission failure" — ticket L2 from the event-tap review: launched via Finder or `open`, a missing Accessibility permission only prints to stderr and the app quits with no visible message.

A user who opens Rustkey from Finder before allowing Accessibility sees the app vanish with no explanation; the guidance exists, but only on a terminal nobody is watching. The same happens when the event tap cannot be created. prd.md §8.3 and §7.4 make the permission the first thing the user must understand.

**The user's words:** chosen from the open tickets while the signing certificate is pending.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A system `NSAlert` (warning style) states the problem and offers **Open System Settings** (the Accessibility pane) and **Quit**; the app quits after either | A custom window; a menu-bar item that waits | The app has no other surface before the tap exists; the system alert is the design system's way to say one thing and offer one action |
| The alert's text and the pane's URL live in `MenuContent.swift` as a value, like `SecureInputNotice` | Strings inline in `main.swift` | The text and URL can then be tested without drawing a window |
| The system's own Accessibility prompt stays (`AXIsProcessTrustedWithOptions` with the prompt) | Suppressing it so only our alert shows | The system prompt is what adds Rustkey to the Accessibility list, so the user has a switch to turn on |
| The stderr line stays | Removing it | A launch from a terminal still sees it |

**Proposals not asked for:** Starting the tap as soon as permission is granted, without a relaunch (the watchdog already rebuilds a tap when trust returns). Dropped unless kept.

## Acceptance criteria

- **AC-001** prd.md §8.3: Given Accessibility is not allowed, the notice Rustkey shows is titled "Rustkey needs Accessibility access", tells the user to allow Rustkey under System Settings → Privacy & Security → Accessibility and open it again, and its button opens `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility`.
- **AC-002** prd.md §8.3: Given the event tap cannot be created, the notice is titled "Rustkey could not start", names the Accessibility permission as the thing to check, and opens the same pane.
- **AC-003** manual — prd.md §7.4: Given Rustkey launched from Finder without Accessibility, when it starts, then a visible alert with **Open System Settings** and **Quit** appears in front, and Open System Settings opens the Accessibility pane.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `macos/Tests/MenuTests.swift` › `permissionNoticeFailures` | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Tests/MenuTests.swift -L rust/target/release -lrustkey_ffi -o /tmp/rustkey-menu-tests && /tmp/rustkey-menu-tests` |
| AC-002 | `macos/Tests/MenuTests.swift` › `permissionNoticeFailures` | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Tests/MenuTests.swift -L rust/target/release -lrustkey_ffi -o /tmp/rustkey-menu-tests && /tmp/rustkey-menu-tests` |
| AC-003 | manual | Needs a GUI launch with Accessibility revoked: remove Rustkey from the Accessibility list, open it from Finder, and look |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Build and run paragraph names the alert; the design system adds the launch-failure alert component and its intro names the new surface
- [x] The change's record links the PRD section it implements — AC-001/AC-002 cite prd.md §8.3, AC-003 §7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: AC-003 needs Rustkey removed from the Accessibility list and a Finder launch; the user chose to do hand checks later, so it is owed together with the punctuation check; `Rustkey.app` is rebuilt

## Must never break

- With Accessibility allowed, launch is unchanged: no alert, the menu bar item appears and typing works.
- The app never installs a tap without the permission (the watchdog's §8.3 guarantee).

## Out of scope

- Waiting for the permission and starting without a relaunch (the proposal above).
- Any menu-bar state for a missing permission.

## Review

- **Recommended and chosen:** UI review, because the diff touches `areas.ui` (`macos/Sources/App/main.swift`, `MenuContent.swift`). Code and Security did not fire (no public surface, two source files, low risk). Run without asking, as low risk allows.
- **Verdicts:** ui-reviewer r1 → `.sdlc/.work/findings/2026-12-04-m-permission-alert/ui-reviewer-r1.md` → PASS (no high; UIR-1, UIR-2 medium; UIR-3–UIR-5 low).
- **Fixed:** UIR-2 the tap-failure copy no longer says "keyboard tap" ("macOS did not let Rustkey read the keyboard"); UIR-1 in part, the missing-permission message now says "Turn on Rustkey…", matching the switch the system prompt already added to the list; UIR-3 Escape triggers Quit; UIR-5 the design system's intro names the alert as a surface.
- **Tickets:** UIR-1 the system Accessibility prompt and Rustkey's alert appear together on a first launch, and which one is in front is not fixed (to confirm in the AC-003 hand check; the sequencing fix goes with the "start without relaunch" proposal); UIR-4 `NSApp.activate(ignoringOtherApps:)` is deprecated on macOS 14 (same call as `SettingsView.swift`).
- **Drift and manual checks:** no deviations. AC-001 and AC-002 were recorded red, then pass (`MenuTests.permissionNoticeFailures`). AC-003 is manual and still owed: the user deferred the hand checks.
- **Lessons filed:** None.
