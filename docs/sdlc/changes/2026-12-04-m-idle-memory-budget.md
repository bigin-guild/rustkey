# Idle memory within the 10 MB budget, with a check

## Why

**Request (verbatim):** "explain why 22, and it acceptable or not?", then, of the proposed fixes, "yes, do 1 and 3": (1) build Settings only when it is opened, and (3) make the budget testable as the physical footprint at idle, before Settings is first opened, with a check.

The Intel Mac check measured Rustkey's physical footprint at 22 MB, against constitution §IV's "process RAM under 10 MB" and prd.md §1.3 "RAM < 10MB". No change had measured it before.

Proof and root cause, measured on this Mac:
- An empty AppKit menu-bar app is 6.2 MB.
- The same app building a hidden SwiftUI form at launch is 16 MB: the first SwiftUI hosting view loads SwiftUI's runtime and type data.
- `main.swift` builds `SettingsWindowController` at launch, so Rustkey pays that 10 MB even when Settings is never opened.
- A trial build that created Settings on first open measured 8.4 MB at idle.

## Decisions

| Decision | Chosen | Ruled out | Why |
|---|---|---|---|
| When Settings is built | On the first "Settings…", then kept and reused | At launch | Saves about 10 MB in the normal state, where Settings is never opened |
| What the budget measures | Physical footprint (`vmmap`'s "Physical footprint"), 3 seconds after launch, before Settings is first opened | RSS; a footprint that includes Settings open | Physical footprint is what macOS charges the app; RSS counts shared frameworks. The owner chose "idle, before Settings" |
| The check | `make test-memory` (`scripts/test-memory.sh`) launches the built app's binary, measures and quits it, and fails at 10 MB or more. It refuses to run while another Rustkey runs | Adding it to `make test-shell` | Two running copies would both rewrite keys, and the developer usually has Rustkey running; a separate target keeps `test-shell` usable |
| Constitution | §IV amended (v1.3.0) to define the idle footprint, name `make test-memory`, and require it for changes to the shell's launch or key path | Leaving "process RAM" undefined | The owner chose a testable definition |

**Proposals not asked for (dropped unless kept):** shrinking the engine's dictionary index (about 1.2 MB).

## Acceptance criteria

- **AC-001** constitution §IV, prd.md §1.3: Launched and left idle for 3 seconds, with Settings never opened, the built app's physical footprint is under 10 MB, and `make test-memory` says so; at 10 MB or more it fails with the measured value.
- **AC-002** manual: "Settings…" still opens the Settings window in front; a second "Settings…" brings back the same window rather than a new one, and its settings keep working.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | scripts/test-memory.sh › idle footprint | `make app && sh ./scripts/test-memory.sh` |
| AC-002 | manual | Needs the running app's menu; checked by clicking "Settings…" twice through System Events and counting Settings windows |

## Must never break

- Typing, the menu, the permission wait and the refused-tap alert work as before.
- The Settings window looks and behaves as the tabbed window does today.
- `make test-memory` never leaves a Rustkey it started running, and never runs beside another Rustkey.

## Out of scope

- Memory once Settings has been opened (about 10 MB more, from SwiftUI).
- The dictionary index size (the dropped proposal).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's testing section describes the idle budget and `make test-memory`; the constitution §IV (v1.3.0) defines the budget
- [x] The change's record links the PRD section it implements — AC-001 cites prd.md §1.3 and constitution §IV
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — in the running app, "Settings…" was clicked three times through System Events, closing the window once, and showed the same single "General" window each time. The footprint was 8.6–8.9 MB at idle across six runs, and 24 MB after Settings opened

## Review

- **Fired and ran:** UI review, because the diff touches `areas.ui` (`macos/Sources/App/main.swift`). Code review and security review did not fire: low risk, no public surface, one source file. It ran without asking, as low risk allows.
- **Verdict:** ui-reviewer r1 → `.sdlc/.work/findings/2026-12-04-m-idle-memory-budget/ui-reviewer-r1.md` → PASS (no high or medium). AC-002 was checked by reading: built on first use, kept, and not released when closed. Both of the script's must-never-break lines hold.
- **Fixed:** two lows in `scripts/test-memory.sh`.
  - Locale: the footprint is now parsed in the C locale. Under `de_DE`, the old parsing read "21.9M" as 21504 KB; it now reads 22425.
  - Exit trap: it is now set before the launch, and INT, TERM and HUP exit through it. Stopping the script mid-run with SIGTERM left no Rustkey running.
  - The test change is recorded as a deviation, and `red --at d366f21` saw the check fail.
- **Tickets:**
  - On a Mac where the new build has no Accessibility yet, macOS's prompt may stay on screen after the check quits its copy (unconfirmed).
  - The reviewer proposed one design-system line saying the Settings window is built on first open and reused; this is for the owner to decide.
- **Drift:** the README paragraph, recorded as a deviation.
- **Lessons filed:** none.
