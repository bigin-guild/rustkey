# First launch waits in the menu bar for Accessibility

## Why

**Request (verbatim):** "two permission alert show up", then, asked how first launch should behave: "Wait in menu bar". On the Intel Mac hand check (`build/intel-handoff/HANDOFF.md` §4), a first launch without Accessibility showed macOS's own Accessibility prompt and Rustkey's "Rustkey needs Accessibility access" alert together, Rustkey's in front. This is ticket UIR-1 of `2026-12-04-m-permission-alert.md`, whose fix went with the proposal "start the tap as soon as permission is granted, without a relaunch".

Root cause: `main.swift` calls `AXIsProcessTrustedWithOptions` with the prompt, which shows macOS's dialog and adds Rustkey to the Accessibility list. In the same call it finds no trust and runs Rustkey's own modal alert, which then quits the app. prd.md §8.3 makes the permission the first thing the user must understand; one dialog says it better than two.

## Decisions

| Decision | Chosen | Ruled out | Why |
|---|---|---|---|
| Who asks | macOS's own prompt only | Rustkey's alert only; both | The user's choice. The system prompt is what adds Rustkey to the Accessibility list |
| Without permission | The app starts its menu bar item and installs no tap; the watchdog's one-second tick installs the tap once trust arrives | Quitting and asking for a relaunch | The watchdog already rebuilds a missing tap when trusted (`TapWatchdog.tick`) and never touches one without trust, so §8.3 holds |
| Where the missing permission shows | At the top of the menu, while `AXIsProcessTrusted()` is false: a disabled title "Rustkey needs Accessibility access", a disabled hint, and "Open Accessibility Settings…" | A changed status-item look (a warning symbol) | The menu is rebuilt each time it opens, so the items go away by themselves once permission is on. The design system has no warning icon, and adding one is a separate call |
| The tap refused while trusted | Keeps the "Rustkey could not start" alert and quits | Waiting for that too | A refusal with the permission granted is not something the user can fix by waiting |

**Proposals not asked for (dropped unless kept):** a warning mark on the status item while the permission is missing.

## Acceptance criteria

- **AC-001** prd.md §8.3: Given Accessibility is not allowed when Rustkey starts, the tap start reports waiting for permission, installs no tap and shows no alert; once Accessibility is turned on, the next watchdog tick installs the tap once. Given it is allowed, the start reports running; given it is allowed but the tap is refused, it reports failed (the "Rustkey could not start" alert).
- **AC-002** prd.md §7.4, §8.3: While Accessibility is not allowed, the menu's notice is titled "Rustkey needs Accessibility access", tells the user to turn on Rustkey under System Settings → Privacy & Security → Accessibility and that typing starts once it is on (no "open Rustkey again"), and offers "Open Accessibility Settings…", which opens `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility`. While it is allowed, the menu shows no notice.
- **AC-003** manual, prd.md §7.4: On a Mac that has never allowed Rustkey, `open Rustkey.app` shows only macOS's Accessibility prompt, and the menu bar shows the Rustkey item. Turning Rustkey on in System Settings makes `vieejt` Space type `việt ` in TextEdit within a few seconds, without reopening the app.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/TapWatchdogTests.swift › startFailures | `swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o /tmp/rustkey-watchdog-tests && /tmp/rustkey-watchdog-tests` |
| AC-002 | macos/Tests/MenuTests.swift › permissionNoticeFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Tests/MenuTests.swift -L rust/target/release -lrustkey_ffi -o /tmp/rustkey-menu-tests && /tmp/rustkey-menu-tests` |
| AC-003 | manual | Needs a Mac (or a reset with `tccutil reset Accessibility dev.rustkey.app`) where Rustkey has no Accessibility entry, a GUI launch and real key presses; checked by hand on the Intel Mac |

## Must never break

- With Accessibility allowed, launch is unchanged: no dialog, the menu bar item appears and typing works.
- The app never installs or re-enables a tap without the permission (§8.3, the watchdog's guarantee).
- The Secure Input items, the language items, Settings and Quit stay in the menu as they are.

## Out of scope

- A changed status-item look while the permission is missing (the dropped proposal).
- Rewording macOS's own prompt, which Rustkey cannot change.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's launch paragraph says Rustkey waits in the menu bar and starts without a relaunch; design-system.md describes the menu notice and narrows the launch alert to a refused tap
- [x] The change's record links the PRD section it implements — AC-001 and AC-002 cite prd.md §8.3, AC-002 and AC-003 §7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: AC-003 needs Rustkey's Accessibility entry reset and a GUI launch with real key presses; `Rustkey.app` is rebuilt and the steps were handed to the user for the Intel Mac hand check, so it is owed with the handoff's §4 checks

## Review

- **Fired and ran:** UI review, because the diff touches `areas.ui` (`macos/Sources/**`). Code review and security review did not fire: low risk, no public surface, 5 source files and fewer than 300 added lines. It ran without asking, as low risk allows.
- **Verdict:** ui-reviewer r1 → `.sdlc/.work/findings/2026-12-04-m-wait-for-permission/ui-reviewer-r1.md` → PASS (no high, one medium, two low).
- **Fixed:** the medium finding. The menu hint reused the 100-character alert sentence, and since `NSMenu` items never wrap, the whole menu became about twice as wide. It is now two short lines, `PermissionNotice.menuHints`, and `MenuTests.permissionNoticeFailures` checks each is at most 60 characters. The test change is recorded as a deviation and `red --at c4a1cfc` saw it fail.
- **Tickets:**
  - The notice title and its hints are the same gray. An SF Symbol on the title, as Secure Input has `lock.fill`, would be a design-system addition for the owner to decide.
  - The menu says "Open Accessibility Settings…" while the refused-tap alert says "Open System Settings", for the same pane.
- **Manual:** AC-003 was checked by reading. `main.swift` no longer stops when trust is missing, `EventTapManager.start` returns true while waiting, and the watchdog's tick installs the tap once the permission is granted. The hand check on the Intel Mac is still owed.
- **Lessons filed:** none.
