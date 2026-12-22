# A click ends the word being typed

## Why

**Request (verbatim):** "i found a bug, when i typing an email on a input, it ending with vn, then i focus to next input and continue typing, the vn apear in that input before the first char i type"

**Proof:** type `me@example.vn` in one field, click into the next field, then type `tiee`. The new field shows `vntiê` instead of `tiê`.

**Root cause:** the tap receives mouse downs (`EventTapInput.mask`), but `EventTapManager.handle` only uses them to break a Globe or modifier hold. It never ends the word. `@` and `.` end words, so the engine still holds `vn`, which the shell believes is on screen. Tab ends the word through the FFI (`Input::Other`); a click doesn't. The next key that changes the rendering (`ee` → `ê`) makes the FFI send backspaces for the two letters it thinks are there and retype the whole word, `vntiê`, into the empty field.

## Decisions

| Decision | Chosen | Ruled out | Why |
|---|---|---|---|
| What ends the word | Every mouse down (left, right, other): `EventTapInput.endsWord`, and `processor.reset()` in `handle` | Watching the focused element through Accessibility | A click is what moves focus between fields; the tap already receives it. An Accessibility observer per app costs far more and misses nothing a click doesn't catch here. |
| Media and brightness keys (system-defined events) | Keep the word | Ending it too | They don't move focus; turning the volume down mid-word shouldn't drop it. |

## Acceptance criteria

- **AC-001** A left, right or other mouse down ends the word being typed; a system-defined event or a modifier change doesn't.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/ClickEndsWordTests.swift › clickEndsTheWordFailures | `mkdir -p rust/target && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/System/ModeShortcut.swift $test_support macos/Tests/ClickEndsWordTests.swift -framework CoreGraphics -o rust/target/click-ends-word-tests && rust/target/click-ends-word-tests` |

## Must never break

- Globe and the custom shortcut still see clicks as an interruption (`GlobeChordTests`).
- Clicks still pass through to the app; the tap never swallows them.

## Out of scope

- Continuing a word after a click in the same field. A click mid-word ends it there too, so `tie`, click, `s` gives `ties`, not `tiế`. The shell can't tell whether a click moved the focus, and keeping a word across a click is what caused this bug.
- Focus changes with no input event at all: a page that moves the focus by itself, or a window switch with no click or key. The word ends at the next key that ends words.

## Review

- **Fired:** the UI review, because `macos/Sources/**` is the UI area. It ran as `sdlc:ui-reviewer` on opus; the change has no visual surface, so it was reviewed as input behaviour.
- **Round 1: PASS.** No high findings. It checked text selection, right-click and menu-bar clicks, secure input, sentence capitals and both must-never-break lines.
- **Fixed:** the README now says a click ends the word; Out of scope states the same-field trade-off.
- **Not fixed:** the test checks the `endsWord` predicate and the tap mask, not the `processor.reset()` call in `EventTapManager.handle`, which needs a live tap. The Globe tests have the same gap.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's English words section: a click ends the word without changing it
- [x] The change's record links the PRD section it implements — [PRD §7.1](../prd.md) (EventTapManager: reset the buffer to a new word instead of editing a word that has drifted)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: a click and keys sent by a script bypass the tap ([knowledge/gotchas/testing-the-event-tap.md](../../../knowledge/gotchas/testing-the-event-tap.md)); `make app` builds, and the repro in Why is left for a real click (PR description)
