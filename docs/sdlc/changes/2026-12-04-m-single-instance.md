# One Rustkey at a time

## Why

**Request (verbatim):** "fix all items, except 7 as accepted" — audit item 3: a single-instance guard at launch.

Two copies of Rustkey (say the Homebrew one in `/Applications` and a build in the repo) each install a key tap with their own engine, and both let through events marked as injected by "Rustkey", so a key is transformed twice or a word is garbled. Opening the same bundle again doesn't start a second copy (macOS reopens the running one), so the guard is for a second, different bundle.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A second copy quits before it prompts for Accessibility or installs its tap, after asking the running copy to show Settings | Quitting silently; taking over from the first copy | The user who opened it sees something happen; the first copy keeps the permission and its state |
| The ask is a local `DistributedNotificationCenter` post with no payload | XPC or an Apple Event | Nothing to carry; it never leaves the Mac (Constitution § III) |
| Reopening the running copy (Finder, Spotlight, Dock) also shows Settings | Doing nothing on reopen | A menu-bar app has no window, so opening it again otherwise looks broken |

## Acceptance criteria

- **AC-001** Given another process runs Rustkey's bundle ID, when Rustkey launches, then it finds that copy; its own process and other apps don't count.
- **AC-002** Given a second copy is launched, then it quits without a key tap and the running copy shows its Settings window. (manual)
- **AC-003** Given Rustkey runs, when the user opens it again, then its Settings window shows. (manual)

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SingleInstanceTests.swift › findsAnotherCopyOnly | `mkdir -p rust/target && swiftc -O macos/Sources/System/SingleInstance.swift macos/Tests/SingleInstanceTests.swift -o rust/target/single-instance-tests && rust/target/single-instance-tests` |
| AC-002 | manual | needs two app bundles running at once; checked by hand with a build-folder copy beside the installed app |
| AC-003 | manual | needs Launch Services' reopen event; checked by hand with `open Rustkey.app` while it runs |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README "Menu bar and Settings"; design-system.md "Components and states"
- [x] The change's record links the PRD section it implements — [prd.md §8](../prd.md#8-các-vấn-đề-hệ-thống-bắt-buộc-phải-xử-lý) (system issues the shell must handle) and §7 Swift Shell
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — built the app; a second copy from another folder quit and the running copy showed Settings; `open Rustkey.app` while it ran showed Settings after the window was closed; three rounds of `open -n` on two copies at once left exactly one running

## Must never break

- A single copy launches as before: the Accessibility prompt, the tap, the menu bar.
- No connection leaves the Mac.

## Out of scope

- Choosing which of two copies should win (the first one running stays).

## Review

- **Recommended and chosen:** UI (the diff touches `macos/Sources`); chosen by the trigger list, not asked (low risk). Code and security did not fire (no public surface, 4 source files).
- **Verdicts:** UI → `.sdlc/.work/findings/2026-12-04-m-single-instance/ui-reviewer-r1.md` → PASS
- **Fixed:** UI-2 (two copies started together could both quit): only a newer live copy quits, oldest launch then lowest PID wins (`SingleInstance.yields`; `macos/Tests/SingleInstanceOrderTests.swift`; three simultaneous launches by hand left one copy each time); UI-1 design-system line; UI-5 comment; UI-6 README wording
- **Tickets:** UI-3 — while the first copy shows its launch-failure alert, a second copy's request goes unheard (the observer is registered after the tap starts); UI-4 — any local process can post the show-Settings notification and bring Settings forward (no payload read; a nuisance only)
- **Drift and manual checks:** deviation for `SingleInstanceOrderTests.swift` and `design-system.md`; AC-002 and AC-003 checked by hand on the built app (see Definition of Done)
