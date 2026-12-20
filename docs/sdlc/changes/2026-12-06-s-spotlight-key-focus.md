# Vietnamese in Spotlight: send the text to the app that has the keys

## Why

**Request (verbatim):** "spotlight cant show tiếng việt". This is the first open item of docs/sdlc/todo.md: letters dropped in Spotlight, Safari, Arc and Raycast address bars.

**Proof.** The user opened Spotlight over TextEdit and typed `vieetj`: Spotlight was missing the marked letters, and the missing text appeared in TextEdit.

**Root causes.** First, Rustkey swallows the key that changes a word and posts the new text with `CGEvent.postToPid` to the frontmost app (`EventTapManager` caches it from `NSWorkspace`). Spotlight's panel takes the keyboard without becoming the frontmost app: with it open, `NSWorkspace.frontmostApplication` stayed on the app behind it, while the Accessibility focused application was Spotlight (`com.apple.campo` on macOS 26). So the text went to the app behind. Raycast and Alfred use the same kind of panel.

Second, once the text reached Spotlight, it showed `vviệt`: Spotlight completes the query inline and selects the suggestion, so a backspace removes the suggestion instead of a letter. Chrome's address bar does the same, and Rustkey already types there by selecting the word and retyping it.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| When a word is replaced, ask Accessibility for the app with the keyboard (the system-wide focused application) and post to it, with its bundle ID choosing the injection strategy. Without an answer, or when it is the frontmost app, nothing changes | Posting through the event tap's proxy, or to the session tap | prd.md § 7.2 pins the text to one process so it can't follow a focus change mid-injection, and every per-app strategy was tried by hand with `postToPid`; this keeps both |
| When the lookup can't complete (Spotlight busy with the last key: 2 of 100 lookups right after a letter), use the app it last named; when it names no app, use the frontmost | Falling back to the frontmost app on every failure | That fallback sent the last letter of a word to the app behind Spotlight in the hand check |
| Spotlight (`com.apple.campo` on macOS 26, `com.apple.Spotlight` before) types by select-and-retype, as Chrome does | Backspaces, as for other apps | With backspaces the inline suggestion takes one, leaving a stray letter (`vviệt`); select-and-retype gave `việt` in 4 of 4 runs |
| The lookup runs only on keys that change the word, not on every key, with a 50 ms Accessibility timeout | A second, listen-only tap at the annotated session level, which reads each key's target for free | That tap learns the target only after a key reaches it, so the first key after focus moves (opening or leaving Spotlight) would go to the old app; the lookup has no stale case |
| Measured on the M4 (constitution § IV): the lookup takes 0.12 ms at p50 and 0.27–0.41 ms at p99, over 300 calls each with TextEdit and Spotlight focused; the slowest single call was 38 ms. It adds to replaced keys only | | Well under the 100 ms injection budget (prd.md § 8.2), and the timeout bounds an app that hangs |

## Acceptance criteria

- **AC-001** Given another process has the keyboard while a different app is frontmost (Spotlight over TextEdit), when a word is replaced, then the text and the injection strategy go to the process with the keyboard.
- **AC-002** Given Accessibility names no app, or names the frontmost one, then the text goes to the frontmost app with its strategy, as before.
- **AC-004** Given Spotlight (`com.apple.campo` or `com.apple.Spotlight`) has the keys, then the word is replaced by select-and-retype.
- **AC-003** Given Rustkey is running and Spotlight is open over TextEdit, when `vieetj` is typed, then Spotlight shows `việt` and TextEdit is unchanged.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/KeyProcessorTests.swift › aPanelWithTheKeysGetsTheText | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/Input/KeyProcessor.swift macos/Sources/Input/TextInjector.swift macos/Sources/Input/InjectionStrategy.swift macos/Sources/Input/KeyLayout.swift macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/KeyProcessorTests.swift -L rust/target/release -lrustkey_ffi -framework Carbon -framework AppKit -o rust/target/key-processor-tests && rust/target/key-processor-tests` |
| AC-002 | macos/Tests/KeyProcessorTests.swift › withoutAnotherFocusedAppTheFrontmostGetsIt | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/Input/KeyProcessor.swift macos/Sources/Input/TextInjector.swift macos/Sources/Input/InjectionStrategy.swift macos/Sources/Input/KeyLayout.swift macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/KeyProcessorTests.swift -L rust/target/release -lrustkey_ffi -framework Carbon -framework AppKit -o rust/target/key-processor-tests && rust/target/key-processor-tests` |
| AC-004 | macos/Tests/InjectionStrategyTests.swift › mappingFailures | `mkdir -p rust/target && swiftc -O macos/Sources/Input/InjectionStrategy.swift macos/Tests/InjectionStrategyTests.swift -o rust/target/strategy-tests && rust/target/strategy-tests` |
| AC-003 | manual | needs Spotlight open and keys posted at the HID tap with Rustkey running (knowledge/gotchas/testing-the-event-tap.md) |

## Must never break

- Text in an ordinary app, with Spotlight closed, goes to the frontmost app with its strategy (Chrome, Terminal, Adobe).
- A word the injector couldn't deliver still ends, and its key still goes through.
- No keystroke or typed text is logged or kept (constitution § III): the lookup reads only a process ID.

## Out of scope

- Safari and Arc address bars, where the inline suggestion is a separate cause; the todo item stays open for them.
- Per-app Vietnamese or English mode for Spotlight: the mode still follows the frontmost app.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README § Injection strategies (the app with the keyboard, Spotlight's strategy and language), CHANGELOG Unreleased, todo
- [x] The change's record links the PRD section it implements — ## Decisions: prd.md § 7.2 and § 8.2
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — keys posted at the HID tap with Rustkey running: Spotlight over TextEdit, `vieetj` → `việt` in 4 of 4 runs with TextEdit untouched (main: `viet`, the rest in TextEdit); `tieengs` in TextEdit → `tiếng`

## Review

**What fired:** UI (`macos/Sources/**`). Code and security didn't: no public surface changed, and risk is low.

**Round 1.** `sdlc:ui-reviewer` PASS. Nothing visible changed.
- UR1-L1, fixed: the README says Spotlight types in the language of the app behind it.

**Lessons filed:** none.
