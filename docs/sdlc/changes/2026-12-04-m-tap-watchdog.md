# Tap watchdog and session recovery

## Why

**Request (verbatim):** "continue roadmap" — the next item is PRD §11 priority 2, the event-tap watchdog (prd.md §7.1, §8.2, §8.3).

A periodic watchdog that re-enables a tap macOS disabled silently, teardown and rebuild of the tap across user-session switches (`NSWorkspaceSessionDidResignActive` / `DidBecomeActive`), and immediate cancellation of the tap when Accessibility permission is revoked mid-run so the desktop keyboard never hangs. The existing `tapDisabledBy*` re-enable and buffer reset stay.

**The user's words:** None asked.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The watchdog's decision logic lives in a Foundation-only `TapWatchdog` whose effects (trust check, tap state, re-enable, teardown, rebuild, reset) are injected closures; `EventTapManager` wires them to CGEvent calls | A timer inside `EventTapManager` calling CGEvent directly | The lifecycle can then be proven by tests that never create a real tap; CGEvent calls need a GUI session and cannot be asserted |
| One tick per second on the main run loop, in `.common` modes | 100–250 ms ticks; a `DispatchSourceTimer` on a background queue | One second bounds recovery well below what a user notices while waking the CPU 4–10× less; main-run-loop ticks serialize with the tap callback and need no locking |
| Accessibility is checked before re-enabling anything: the watchdog tears the tap down when untrusted, and the `tapDisabledBy*` callback does not re-enable an untrusted tap either | Re-enable first and let the next tick cancel | Re-enabling a tap whose permission was just revoked is the operation §8.3 warns about; the safe order costs one branch |
| Once permission returns, the next tick rebuilds the tap and drops the pending word | Requiring a relaunch, or leaving the app inert until one | The request is that the keyboard never hangs; a watchdog that can rebuild after a session switch can also rebuild after re-granting, and a dead app with a live menu bar is worse than a recovered one |
| A session resign invalidates the tap and removes its run-loop source; becoming active rebuilds it | Keeping the tap across sessions | PRD §7.1: the tap must be recreated after a user-session switch |

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** Given a tap that is present, enabled and trusted, when the watchdog ticks, then it re-enables nothing, rebuilds nothing, tears nothing down and resets nothing. — prd.md §7.1
- **AC-002** Given a trusted, present tap that is disabled, when the watchdog ticks, then it re-enables the tap once and drops the pending word. — prd.md §7.1, §8.2
- **AC-003** Given Accessibility is not trusted and a tap is present, when the watchdog ticks, then it tears the tap down at once and does not re-enable it; later ticks while untrusted leave it down. — prd.md §8.3
- **AC-004** Given the tap was torn down while Accessibility was untrusted, when trust returns and the watchdog ticks, then it rebuilds the tap once and drops the pending word. — prd.md §8.3
- **AC-005** Given a running tap, when the user session resigns, then the tap is torn down at once and the pending word dropped, and ticks while the session is gone do nothing. — prd.md §7.1
- **AC-006** Given the tap was torn down by a session resign, when the session becomes active again, then the tap is rebuilt once and the pending word dropped; a following tick does not rebuild it again. — prd.md §7.1
- **AC-007** manual — Given the app running and transforming keys, when Accessibility is revoked in System Settings, then the keyboard stays usable and Rustkey stops transforming, and after the permission is granted again typing transforms once the next tick runs. — prd.md §8.3
- **AC-008** manual — Given the app running, when the user switches to another login session and back, then typing transforms again. — prd.md §7.1

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `macos/Tests/TapWatchdogTests.swift` › `healthyTickFailures` | `swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o /tmp/rustkey-watchdog-tests && /tmp/rustkey-watchdog-tests` |
| AC-002 | `macos/Tests/TapWatchdogTests.swift` › `disabledTickFailures` | `swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o /tmp/rustkey-watchdog-tests && /tmp/rustkey-watchdog-tests` |
| AC-003 | `macos/Tests/TapWatchdogTests.swift` › `untrustedTickFailures` | `swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o /tmp/rustkey-watchdog-tests && /tmp/rustkey-watchdog-tests` |
| AC-004 | `macos/Tests/TapWatchdogTests.swift` › `trustRestoredFailures` | `swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o /tmp/rustkey-watchdog-tests && /tmp/rustkey-watchdog-tests` |
| AC-005 | `macos/Tests/TapWatchdogTests.swift` › `sessionResignFailures` | `swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o /tmp/rustkey-watchdog-tests && /tmp/rustkey-watchdog-tests` |
| AC-006 | `macos/Tests/TapWatchdogTests.swift` › `sessionReturnFailures` | `swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o /tmp/rustkey-watchdog-tests && /tmp/rustkey-watchdog-tests` |
| AC-007 | manual | No harness revokes Accessibility live: run `make app`, type in TextEdit, revoke Accessibility in System Settings and watch the keyboard |
| AC-008 | manual | Fast user switching needs a second login session: `make app`, switch users and back, type in TextEdit |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Build and run paragraph now names automatic re-enable/rebuild, the instant stop when Accessibility is revoked and the recovery after it is granted again
- [x] The change's record links the PRD section it implements — AC-001/AC-002/AC-005/AC-006 cite prd.md §7.1; AC-002 also §8.2; AC-003/AC-004/AC-007 cite §8.3; AC-008 cites §7.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the rebuilt app was reopened; the user revoked Accessibility live (keyboard stayed usable, typing stopped, re-granting restored it) and fast-user-switched away and back (typing transformed again)

## Must never break

- Escape still restores the exact raw keys; a watchdog re-enable or rebuild drops the pending word instead of transforming it against a stale display.
- The key-decision path stays under 1 ms: trust and tap-state checks run on the timer, never per key; the `tapDisabledBy*` branch stays rare.
- Secure Input still passes every key untouched, and injected keystrokes are still never processed again.
- At most one tap exists: a rebuild runs only when no tap is present, and a teardown invalidates the port and removes its source.

## Failure modes

- Teardown or rebuild racing the tap callback → both run on the main run loop, which serializes them; covered by AC-005/AC-006.
- A rebuild that fails (`tapCreate` returns nil) → the tap stays absent, the next tick tries again, and the app keeps running; no crash or error dialog.
- Accessibility revoked between a trust check and a re-enable → the next tick (within one second) tears the tap down; the `tapDisabledBy*` branch also refuses to re-enable an untrusted tap.
- The timer outliving the manager → `deinit` stops it and removes the observers.

## Out of scope

- A menu-bar notice or alert when Accessibility was revoked, and a manual retry control.
- Back-off or jitter on repeated rebuild attempts; one attempt per tick is bounded and cheap.
- Terminating the app after permanent permission loss.
- Any change to `tapDisabledBy*` handling other than refusing to re-enable an untrusted tap.

## Review

- **Recommended and chosen:** UI review, from the trigger table: the diff touches `areas.ui` (`macos/Sources/**` is the repo's glob). Code and Security did not fire (`## Public Surface` is none, the diff is small, track M, risk low). Run without asking, as low risk requires.
- **Verdicts:** ui-reviewer r1 → `.sdlc/.work/findings/2026-12-04-m-tap-watchdog/ui-reviewer-r1.md` → PASS (no high, medium or low findings). Nothing UI-facing was in scope: the diff is tap lifecycle, test wiring and README; it entered `areas.ui` only because the glob covers all of `macos/Sources`.
- **High findings:** none.
- **Fixed:** none; no finding of any severity.
- **Tickets:** none.
- **Drift and manual checks:** no deviations from the plan. The six watchdog tests were recorded red before the code (the test build could not find `TapWatchdog`), then passed. AC-007 (revoke Accessibility while typing: the keyboard stays usable, transformation stops, and re-granting restores it within a second) and AC-008 (fast user switch away and back: typing transforms again) were tried by the user by hand on the rebuilt app; both passed. The whole shell suite and both Rust packages pass (`verify.py`).
- **Security:** no security review (low risk, no sensitive area); no dependency was added, so there is nothing to audit.
- **Lessons filed:** None — the re-enable order (trust first) is stated in `TapWatchdog.swift` and prd.md §8.3, and no finding or failure taught anything beyond it.

