# Settings can hide the Rustkey mark in the menu bar

## Why

**Request (verbatim):** "in settings, allow user to select show mark on menu or not"

The mark from `2026-12-04-s-menu-bar-icon` takes menu bar space. Some users want only `VI` / `EN` (prd.md §7, MenuBar and Settings).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A "Show the Rustkey mark" toggle in a new "Menu bar" section of Settings, on by default, stored as `rustkey.showMark` | Putting it in the Input section | It changes how the menu bar looks, not how input works |
| With the mark hidden, the item shows the text `VI` / `EN`, the same as when the mark can't load | A different text style | One fallback path |
| The status item follows the setting at once, built from the emitted values of the mode and the setting | Applying it at the next launch | `knowledge/gotchas/published-willset.md` |

## Acceptance criteria

- **AC-001** prd.md §7: The mark is shown on a fresh install; turning it off is remembered across launches; a stored value of the wrong type falls back to shown.
- **AC-002** prd.md §7: The status item shows the mark and `VI` / `EN` when the setting is on and the mark has loaded, and the text `VI` / `EN` alone when the setting is off or the mark is missing.
- **AC-003** prd.md §7: In the running app, flipping the toggle updates the menu bar at once (manual: only a running app draws the status item).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `macos/Tests/MenuIconTests.swift` › `settingFailures` | `sh scripts/test-menu-icon.sh` |
| AC-002 | `macos/Tests/MenuIconTests.swift` › `contentFailures` | `sh scripts/test-menu-icon.sh` |
| AC-003 | manual | Only a running app draws the status item: `make app`, open Settings, flip the toggle and watch the menu bar |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Settings paragraph and design-system.md (Layout, Components) describe the toggle and the text fallback
- [x] The change's record links the PRD section it implements — every AC cites prd.md §7
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the user flipped the toggle in the running app: the menu bar switched at once and the choice survived a relaunch (the section was then moved after Tone, an order-only change)

## Must never break

- The status item follows the frontmost app's mode, and its accessibility label names the language.

## Out of scope

- Hiding the status item entirely.

## Review

- **What ran:** the UI review (it touches `macos/Sources/**`) and the code review (`## Public Surface` adds `rustkey.showMark`).
- **UI review (`sdlc:ui-reviewer`, round 1): PASS.**
  - Fixed: UI-L1. The "Menu bar" section now comes after "Tone", so the input sections stay together.
  - Ticket: UI-L2. Hidden-mark text is the plain title weight, not semibold; the "one fallback path" decision covers it.
- **Code review, round 1 (built-in `code-review high`): FAIL.** Three low bugs, all fixed:
  - C1: the AC-001 reload now opens the suite anew.
  - C2: the test domains are removed in a `defer`. `cfprefsd` still leaves empty plist files; that is a ticket for every shell test.
  - C3: `Content`'s identity-based `Equatable` is dropped, and the tests pattern-match.
- **Code review, round 2 (`sdlc:code-reviewer`): PASS.** C1–C3 are gone, and no fix added a bug.
- **Tickets:**
  - C4 (pre-existing): every app switch rebuilds the status image even when the mode is unchanged (`removeDuplicates`).
  - C5: the toggle does nothing visible when `StatusMark.svg` is missing.
  - The shell tests leave empty `dev.rustkey.*` plists in `~/Library/Preferences`.
- **Manual:** AC-003, approved by the user.
