# Tone choices laid out like the input method's

## Why

**Request (verbatim):** "inconsistent between radio group" (a screenshot of Settings → Typing in Vietnamese).

In Settings → Typing, "Kiểu gõ" / Input method shows each choice as its own row with the radio on the right. "Dấu thanh" / Tone shows a "Cách bỏ dấu" / "Style" label with the radios stacked on the left. The cause: the method picker hides its label (`.labelsHidden()`) and the tone picker doesn't, so the grouped Form lays them out differently. Part of the Settings window, prd.md § 7.4.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The tone picker hides its label, like the method picker, so both draw one row per choice with the radio on the right | Showing a label on the method picker too | The section headers ("Input method", "Tone") already name each group, and one row per choice is the grouped-Form layout System Settings uses |
| The label "Style" stays in the code, hidden | Removing it | VoiceOver still reads it as the picker's name |

## Acceptance criteria

- **AC-001** Given Settings → Typing, in English and in Vietnamese, then the Tone choices are laid out like the Input method choices: one row each, the radio on the right, and no "Style" / "Cách bỏ dấu" line.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | manual | SwiftUI draws Form radios itself, with no AppKit buttons or accessibility tree off-screen to measure, so the Typing pane is rendered in en and vi and checked by eye |

## Must never break

- Choosing Old or New still sets and keeps the tone style (`MenuTests`).
- Every Settings pane still fits without scrolling (`SettingsWindowTests`).
- Every user-visible string has a Vietnamese entry (`sh scripts/test-localization.sh coverage`).

## Out of scope

- The other panes' layout, and the toolbar's look.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — design-system.md (Typing tab), CHANGELOG Unreleased; README doesn't describe the layout
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — Typing pane rendered in en and vi and checked by eye

## Review

- Fired: UI (`macos/Sources/**`). Ran `sdlc:ui-reviewer` (opus), round 1: PASS, no findings. It checked AC-001 against the en and vi renders.
- `scripts/test-shell.sh` passes (`MenuTests` and `SettingsWindowTests` cover the must-never-break lines).
- Lessons filed: None.
