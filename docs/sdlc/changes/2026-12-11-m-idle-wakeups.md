# One timer for the idle checks

## Why

**Request (verbatim):** "đi lần lượt từng mục đi". The first todo item that doesn't wait on the user's testing, the Intel Mac or a release is: "Idle wakeups: Rustkey wakes ~120 times a minute idle on the Intel run (EVKey ~73, built-in Telex ~7) and spends 12.5 ms CPU a minute; find the timers (likely the one-second tap watchdog and the input-source poll) and wake only on events." Asked how far to go, the user chose "Gộp 1 timer 1s": one timer a second, with tolerance, and no change in how fast anything is noticed.

There are two one-second repeating timers: the tap watchdog (`TapWatchdog.start`, `macos/Sources/Input/TapWatchdog.swift:52`) and the menu bar's typing-block poll (`MenuBar.init`, `macos/Sources/App/MenuBar.swift:41`). Together they account for the ~120 wakeups a minute in docs/benchmarks.md. prd.md §1.3 asks that the user never has to think about the input method, and an app that keeps the CPU awake works against that on a laptop.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The watchdog's timer also refreshes the menu bar mark (`onTick`, called on every tick before the watchdog's own checks), and MenuBar loses its own timer | Two timers; event-driven checks only | The user's choice. Neither Secure Input nor the Accessibility grant has a notification macOS documents, and a slow reaction to a revoked permission can hang the Mac's input |
| The timer gets a 0.2 s tolerance | An exact one-second timer | Lets macOS group the wakeup with other timers' wakeups. A check stays within 1.2 s |
| While the menu is open the refresh keeps the last reading, and closing the menu refreshes once | Moving the shared timer back to the default run-loop mode | The watchdog must keep recovering the tap while a menu tracks; Terminal's Secure Keyboard Entry lets go while Rustkey's menu has focus (recurring defect "A menu reads focus-dependent state when it opens") |
| The mark refreshes on every tick, even while the session is inactive or the permission is missing | Refreshing only when the tap is healthy | The mark's `!` matters most exactly when the permission is missing |

## Acceptance criteria

- **AC-001** — Every watchdog tick refreshes the menu bar mark: when the tap is healthy, when the permission is missing, and while the user's session is inactive.
- **AC-002** — The started watchdog's one timer drives that refresh: started, it refreshes the mark within about a second without any other timer.
- **AC-004** — While Rustkey's menu is open, the once-a-second refresh keeps the last Secure Input reading (the `!` mark and the holder the menu names); closing the menu reads it again.
- **AC-003** — Idle in the menu bar for 60 s, the built app wakes about half as often as before (two one-second timers become one), measured with `bench/sample/rusage.c`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/TapWatchdogTests.swift › main | `mkdir -p .sdlc/.work && swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o .sdlc/.work/watchdog-tests && .sdlc/.work/watchdog-tests` |
| AC-002 | macos/Tests/TapWatchdogTests.swift › main | `mkdir -p .sdlc/.work && swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o .sdlc/.work/watchdog-tests && .sdlc/.work/watchdog-tests` |
| AC-004 | macos/Tests/MenuIconTests.swift › main | `sh scripts/test-menu-icon.sh` |
| AC-003 | manual | Wakeups depend on the whole running app and the Mac; measured by hand on the built app with the benchmark's sampler |

## Must never break

- A revoked Accessibility permission still tears the tap down on the next tick, and a granted one still installs it.
- The menu bar's `!` still appears within about a second when Secure Input turns on or the permission goes.
- The tap's own re-enable on `tapDisabledBy*` events is unchanged.

## Out of scope

- Event-driven checks (the undocumented `com.apple.accessibility.api` notification) and a slower poll.
- The hourly daily-update timer and the input method's process.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG Unreleased, todo.md; no behaviour the README or design-system.md describes changed, and no data flow changed
- [x] The change's record links the PRD section it implements — Why cites prd.md §1.3
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the built app ran idle in the menu bar for 60 s beside 0.5.4 (AC-003, numbers below); the user's own Rustkey was restored after

## Review

**What fired:** UI (the diff touches `areas.ui`). Security and Code didn't fire (low risk, Public Surface none, 5 source files, under 300 lines). Run without asking: low risk.

**UI review (`sdlc:ui-reviewer`).** Round 1: **FAIL — U1** (high). The shared timer runs in `.common` modes, so it kept refreshing while Rustkey's menu was open. Terminal's Secure Keyboard Entry lets go while the menu has focus, so the `!` dropped and the menu lost the holder it names (recurring defect "A menu reads focus-dependent state when it opens"). Fixed: `TypingBlockMonitor` keeps the last reading while the menu is open and reads once on close. AC-004 was added and the user accepted it (trust anchor). L1 (comment) fixed. Round 2: **PASS**. U1 and L1 are gone. One new low, L2: the read on close might come before Terminal takes Secure Input back. It is not seen on a Mac and not a regression, so it's a ticket in todo.md.

**AC-003, measured by hand:** 60 s idle after a 10 s settle, `bench/sample/rusage.c`. Rustkey 0.5.4: 155 wakeups (29 package idle + 126 interrupt). This branch: 75 (14 + 61), about half. CPU 15.6 vs 15.8 ms a minute.

**Drift:** AC-004, StatusMark.swift and MenuIconTests.swift were added for U1 (deviations logged).

**Lessons filed:** None. The case is already the recurring defect above.
