# See, remove and add learned words in Settings

## Why

**Request (verbatim):** "immplement likely worth building list and worth considering list" — item 4 of docs/sdlc/todo.md: "view and edit learned words (PRD 7.4 personal dictionary)".

Settings' Learned Words tab shows only a count and Clear, so one wrong word (an Escape pressed by mistake) costs every word learned. [prd.md § 7.4](../prd.md) names a personal dictionary (từ điển cá nhân) among Settings' panes. The user can now see the words, remove one, and add one by hand.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The tab's row gets `Button` "Edit…" (accessibility label "Edit learned words") beside Clear; it opens a 380 × 360 pt AppKit sheet built the way Remembered apps is: title "Learned words", a `List` of the words sorted, each with `Button` "Remove", then a `TextField` "Word" with `Button` "Add", a caption, and "Done" | The list inline in the tab | The tab sits in a window sized to its content; Remembered apps and Abbreviations already edit lists in a sheet |
| Removing a word saves the remaining list, then clears the engine's list and adds the rest back (`vietkey_clear_learned_words`, then `applyToEngine`) | A new FFI `vietkey_remove_learned_word` | The list holds tens of words; no new C API to keep |
| Add takes one word as its keys are typed (`rows`): no spaces or control characters, trimmed. The same check guards a word learned by Escape | Accepting any text | A learned word matches one word's raw keys, so a phrase could never match |
| `AppState.learnedWords` (sorted, published) replaces the stored `learnedCount`, which stays as its count | Two published values | One source the sheet and the tab both read |

## Acceptance criteria

- **AC-001** Given learned words, when the user removes one, then it is gone from the list, from `learned_words.txt` and from the engine (typing it no longer restores), and the others still restore; removing the last word leaves none.
- **AC-002** Given the sheet's field, when the user adds `rows`, then it is learned (listed, saved, restoring at word end); a word with a space inside, or only spaces, is refused and nothing changes.
- **AC-003** Given Settings' Learned Words tab, then it has "Edit…" (enabled at any count, accessibility label "Edit learned words") opening the sheet on the Settings window, Escape and Done close it, and every new string has its Vietnamese copy.
- **AC-004** Given a word could not be saved (a locked folder), when the user removes it, then the list, the file and the engine keep it.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/LearnedWordsTests.swift › removalFailures | `scripts/test-shell.sh` |
| AC-002 | macos/Tests/LearnedWordsTests.swift › manualAddFailures | `scripts/test-shell.sh` |
| AC-003 | macos/Tests/AppListTests.swift › learnedWordsSheet; macos/Tests/LocalizationTests.swift › vietnameseCopy | `scripts/test-shell.sh` |
| AC-004 | macos/Tests/LearnedWordsTests.swift › removalFailures (the locked folder case) | `scripts/test-shell.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (Settings and the privacy paragraph: Settings lists, removes and adds words), CHANGELOG, design-system.md, todo
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the sheet rendered from the app's own code with nine words and empty (light); the user tries it in the running app before merging

## Must never break

- Learned words stay on this Mac in `learned_words.txt` (0600, folder 0700) and are never logged or sent.
- Clear still removes every word; Escape still learns a word.

## Out of scope

- Editing a word in place (remove it and add the new one).
- Import and export of learned words (item 8, settings backup, covers it).
- Refusing a word that holds Vietnamese marks (`rồi`), which can never match raw keys: ticketed in todo.md.

## Review

**What fired:** Code (a Swift change to the learned-word store) and UI (a new sheet in `macos/Sources/App`). Security didn't fire: risk is low; the word is written to the app's own file, never to a shell, a path or a database.

**Round 1.** `sdlc:code-reviewer` PASS; `sdlc:ui-reviewer` PASS.
- UI M1 / code L1, fixed: Return in the empty field could beep while closing the sheet; `add()` now returns at once on an empty field, as the Abbreviations sheet does.
- UI M2, fixed: a refused word or a change that couldn't be saved only beeped. Its reason now takes the caption's place ("A learned word is one word, with no spaces.", "Rustkey couldn't save the learned words. The list is unchanged."), and a failed Remove shows it too. The design system says so.
- UI M3 and L1, fixed: the Vietnamese empty state is "Chưa có từ đã học nào." (the fixed term) and the caption "Gõ từ theo đúng các phím đã nhấn, ví dụ rows. …".
- UI L2, fixed: the list sorts with `localizedStandardCompare`.
- UI L3, fixed: the design-system bullet is rewrapped.
- Code L2, ticketed in todo.md: Add accepts a word with Vietnamese marks, which never matches typed keys.
- Code L3, accepted: AC-003's test covers the sheet's window and Escape; the button's label and Done are in the design system and the by-hand check.
- Code F1, fixed: the PRD section is a link.
- Code reviewer confirmed the Escape path: its keys never hold a space, so the new check can't drop an escaped word.
- The fixes are small and covered by the full suite and verify, so no second round.

**Drift:** in Deviations: the unsaved-removal test locks its folder instead of making it 0500 (saving makes the folder 0700 first); the localization test checks the reworded caption and the refusal message. The sheet is 360 pt high, not 320, to fit its caption.

**Lessons filed:** none new.
