# The Globe key switches the language

## Why

**Request (verbatim):** "ok keep the separate app, can we use shortcut same as globe key or keep option+z" — then "go ahead, both on by default".

The user wants to switch VI/EN with the Globe (fn) key, the way macOS switches input sources, without losing Option+Z (prd.md §6.1, "Phím tắt chuyển VI/EN tức thì"). Both shortcuts are on by default and each can be turned off in Settings.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A lone Globe tap (pressed and released within 0.5 s, with no other key, modifier, media key or click in between) toggles; Globe+F-keys, Globe+arrows, fn+click and other Globe chords never toggle | Toggling on Globe press | The fn chords (Home/End, F-keys) must keep working; the tap also listens to system-defined and mouse-down events, only to see such chords, and passes them through |
| The tap passes the Globe events through and Settings tells the user to set System Settings → Keyboard → "Press 🌐 key to: Do Nothing" | Swallowing the Globe events | Globe's system action (emoji, input source, dictation) is handled below the event tap, so swallowing is not reliable, and swallowing the release would leave fn stuck for other apps |
| Two Settings toggles, "Option+Z" and "Globe (fn) key", both on by default, stored in UserDefaults | A shortcut recorder | The request names these two keys only (constitution V) |
| The menu's hint names the shortcuts that are on, and is hidden when both are off | A fixed hint | A hint naming a turned-off shortcut is wrong |
| Text says "Globe (fn)", not the 🌐 glyph, except in the quoted System Settings label | The glyph everywhere | design-system.md: no emoji as icons; the quoted label is what macOS shows |

## Acceptance criteria

- **AC-001** prd.md §6.1: Given the Globe shortcut is on, when the Globe key is pressed and released with no other key or modifier in between, then the language toggles once; when another key (an arrow, an F-key, a letter) or a modifier is pressed while Globe is held, then it does not toggle; while Secure Input is on, it never toggles.
- **AC-002** prd.md §6.1: Given Option+Z is turned off, then Option+Z passes through to the app (typing `Ω`) and does not toggle; given Globe is turned off, then a Globe tap does not toggle.
- **AC-003** prd.md §6.1: On a fresh install both shortcuts are on; turning one off is remembered across launches; a stored value of the wrong type falls back to on.
- **AC-004** prd.md §6.1: The menu's disabled hint reads "Option+Z or Globe (fn) switches the language" with both on, "Option+Z switches the language" or "Globe (fn) switches the language" with one on, and is absent with both off.
- **AC-005** prd.md §6.1: Settings' "Switch language with" section has a toggle for each and a footer telling the user to set System Settings → Keyboard → "Press 🌐 key to" → Do Nothing.
- **AC-006** prd.md §6.1: With the app running, a real Globe tap in TextEdit toggles the menu bar between VI and EN, and fn+Left still moves to the line start (manual: synthetic events bypass the tap, see `knowledge/gotchas/testing-the-event-tap.md`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `macos/Tests/GlobeShortcutTests.swift` › `globeTapFailures` | `sh scripts/test-globe.sh` |
| AC-002 | `macos/Tests/GlobeShortcutTests.swift` › `disabledFailures` | `sh scripts/test-globe.sh` |
| AC-003 | `macos/Tests/GlobeShortcutTests.swift` › `settingsFailures` | `sh scripts/test-globe.sh` |
| AC-004 | `macos/Tests/GlobeShortcutTests.swift` › `hintFailures` | `sh scripts/test-globe.sh` |
| AC-005 | `macos/Tests/GlobeShortcutTests.swift` › `noteFailures` | `sh scripts/test-globe.sh` |
| AC-006 | manual | A real Globe press is needed: synthetic events bypass the tap. `make app`, open TextEdit, tap Globe, press fn+Left |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Menu bar and Settings section names the Globe tap, the chords that don't toggle, the two Settings toggles and the "Do Nothing" setting; design-system.md documents the new section and hint
- [x] The change's record links the PRD section it implements — every AC cites prd.md §6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the user ran the rebuilt app in TextEdit: a Globe tap toggles VI/EN; fn+Left, a long fn hold and fn+click don't; the toggles work and turning Globe off stops it

## Must never break

- Option+Z still toggles once and consumes its autorepeats (`knowledge/gotchas/frontmost-app-tracking.md`).
- fn chords (fn+arrows, fn+F-keys, fn+Delete) reach the app unchanged: the tap never consumes a Globe event.
- While Secure Input is on, no shortcut toggles and every key passes through (constitution III).
- Toggling with Globe drops the half-typed word, as Option+Z does.

## Out of scope

- Stopping Globe's own system action from code; the user sets "Do Nothing" once.
- Choosing other keys for either shortcut.

## Review

**Fired:** Code (`## Public Surface` adds two config keys) and UI (the diff touches `macos/Sources/**`). Low risk, so both ran without asking.

**UI review (sdlc:ui-reviewer, round 1): PASS.** Three low findings. The AC-005 wording now uses the section's real label, and the Globe note's copy reads "For Globe to only switch the language, …". Showing the note only while Globe is on is a ticket.

**Code review, round 1 (built-in `code-review high`): FAIL.** My ratings:
- **F1, high:** a Globe chord sent as a system-defined event (brightness, volume, Touch Bar) or fn+click toggled on release. Fixed: the tap also receives system-defined and mouse-down events, marks the hold as a chord and passes them through (`EventTapInput`).
- **F2, medium:** the Globe state survived a tap disable or rebuild. Fixed: `GlobeShortcut.reset()` runs on the tap-disabled events and in the watchdog's `resetBuffer`.
- **F3, low:** a long fn hold toggled. Fixed: a tap must be released within 0.5 s.
- **F4, low:** Secure Input was checked only at release. Fixed: a hold that starts under Secure Input can't toggle.

Each fix has a test in `macos/Tests/GlobeChordTests.swift`, seen failing first.

**Code review, round 2 (sdlc:code-reviewer): PASS.** F1–F4 are gone in every instance. The doc comments it flagged became plain comments in passing.

**Tickets:**
- **N1:** the active tap now also sees every mouse-down, so a main-thread stall could delay clicks. Fix: a listen-only tap for the mouse and system-defined events.
- **N2:** if a Globe press itself emits a system-defined event on some hardware, Globe never toggles there. The AC-006 hand check settles it on this Mac; if it bites, filter on the subtype.
- **N3:** the tap's routing to `GlobeShortcut` is covered only by the hand check.
- **N4:** the hold is timed when the callback runs, not by the event's own timestamp. The event timestamp's unit differs on Apple Silicon (mach ticks), so this stays as is.
- Showing the Globe note only while Globe is on.

**Drift:** `macos/Tests/GlobeChordTests.swift` was added for the round 1 fixes and is recorded as a deviation.

**Manual:** AC-006, a real Globe press in TextEdit. The user checked it by hand and it passed: a Globe tap toggles, and fn+Left, a long hold and fn+click don't.

Lessons filed: [The Globe key in the event tap](../../../knowledge/gotchas/globe-key-in-the-tap.md); F1 added to recurring-defects.md.
