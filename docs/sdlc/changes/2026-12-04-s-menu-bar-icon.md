# The menu bar shows the Rustkey mark before VI/EN

## Why

**Request (verbatim):** "also change the menu display from VI/EN to appicon | VI/EN"

So the status item can be recognised as Rustkey's at a glance, and isn't mistaken for macOS's own input source label (prd.md §7, MenuBar).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The item is the RK mark (`macos/Assets/rustkey-rk-mark.svg`), 12 pt high, then `VI` / `EN` in the system font, semibold, at the menu bar size, no separator | "\| VI" and "· VI"; marks of 14, 11, cap-height and 15 pt; bold and regular text; a green/white dot instead of text | The user's choice after six hand checks |
| Mark and text are drawn into one template image, the mark centred on the capitals | The button's image plus its title | The button centres image and title separately, so they never lined up; a template image lets the system tint both for light, dark and the selected state |
| When the image can't be loaded, the title falls back to the text "VI" / "EN" | Failing to launch | The mode must always be visible |

## Acceptance criteria

- **AC-001** prd.md §7: The menu bar mark loads from the RK mark SVG at 12 pt high, with its aspect ratio kept.
- **AC-002** prd.md §7: The status item is one template image, the mark centred on the capitals of `VI` / `EN` in the semibold system font at the menu bar size; without the mark, the title is "VI" / "EN"; the accessibility label still names the language.
- **AC-003** prd.md §7: The built app bundle holds the mark, and the running app shows the mark followed by VI or EN in the menu bar, legible in light and dark mode (manual: the status item is drawn only in a running app).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `macos/Tests/MenuIconTests.swift` › `markFailures` | `sh scripts/test-menu-icon.sh` |
| AC-002 | `macos/Tests/MenuIconTests.swift` › `titleFailures` | `sh scripts/test-menu-icon.sh` |
| AC-003 | manual | Only a running app draws the status item: `make app`, `open Rustkey.app`, look at the menu bar in light and dark mode |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's Menu bar section and design-system.md (Icons, Layout, Components) describe the mark and text
- [x] The change's record links the PRD section it implements — every AC cites prd.md §7
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the user checked six builds in the menu bar and approved the last: a 12 pt mark centred on semibold VI/EN

## Must never break

- The title still follows the frontmost app's mode, built from the emitted value (`knowledge/gotchas/published-willset.md`).
- The status item's accessibility label still names the language.

## Out of scope

- A setting to hide the mark.

## Review

- **UI review:** it fired because the diff touches `macos/Sources/**`. `sdlc:ui-reviewer`, round 1, gave PASS on the first design (mark, `| VI`).
  - It raised two medium findings: design-system.md still said "no custom image assets" and "text title". Both are fixed: the mark is now recorded as the one exception, and the status item is described as one image.
  - The README line it flagged is rewrapped.
- **Not re-reviewed:** the five later designs (separator, size, weight, a dot, then mark plus text) were each the user's direct request. They were checked by the user in the running app and by rendered previews, not by another review round. The shipped design uses only system fonts and a template image, with no new colours.
- **Tickets:** UI-L1. macOS 13 may not decode the SVG; the title then falls back to `VI` / `EN`, as AC-002 allows. Bundle a PDF if that turns out to matter.
- **Deviations:** one change to the tests went in together with the code (state file).
- **Manual:** AC-003, approved by the user.
