# Escape cancels a pending sentence capital the same way whether the Escape switch is on or off

## Why

**Request (verbatim):** "then working on todo items". This is the open item from code review F2-1 of 2026-12-06-m-escape-learns-twice: "With 'Escape gives back the typed keys' off, Escape with Cmd, Option or Control held, in English mode or under Secure Input keeps a pending sentence capital; with it on, those cancel it. Plain Escape behaves the same both ways."

**Root cause:** with the switch off, `KeyProcessor` handles every Escape itself (`vietkey_end_word`) before the engine sees the key. The FFI's own paths for a modifier, Secure Input and English mode, which mark the sentence start as gone, never run. So the switch changes more than Escape's roll-back.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The switch becomes an engine setting, `vietkey_set_escape_restores(on)`, like Capitalize sentences: the FFI's plain-Escape branch ends the word and passes the key when it's off | Copying the modifier, Secure Input and English checks into `KeyProcessor` | The shell holds no key logic (Constitution § I), and a second copy of those checks could drift from the FFI's |
| `vietkey_end_word` goes: only the Swift shortcut called it | Keeping it unused | Dead export |
| `AppState` hands the switch to the engine at launch and when it changes; `KeyProcessor` and `EventTapManager` lose their `escapeRestores` closures | | One owner for the setting, as for the other engine settings |

## Acceptance criteria

- **AC-001** Given the Escape switch off and a word with a transform, when plain Escape is pressed, then the key passes to the app, the word ends, nothing is given back to learn, and a pending sentence capital stays.
- **AC-002** Given a pending sentence capital, when Escape is pressed with Cmd, Option or Control held, under Secure Input, or in English mode, then the capital is cancelled with the switch off, as with it on.
- **AC-003** Given the switch saved as off, when Rustkey starts, then Escape doesn't roll a word back; once it's turned on, Escape does.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/ffi/tests/escape_switch.rs › switch_off_plain_escape_passes_and_keeps_the_capital | `cargo test --manifest-path rust/ffi/Cargo.toml --test escape_switch` |
| AC-002 | rust/ffi/tests/escape_switch.rs › escape_that_cancels_the_capital_does_so_either_way | `cargo test --manifest-path rust/ffi/Cargo.toml --test escape_switch` |
| AC-003 | macos/Tests/LearnedWordsTests.swift › escapeSwitchReachesTheEngineFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/learned-words-tests && rust/target/learned-words-tests` |

## Must never break

- With the switch on, Escape rolls back and learns on the second roll-back as before.
- Plain Escape keeps a pending sentence capital with the switch on or off.
- The switch's saved value and its backup key stay as they are.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased) and todo (the item moved to Done); the README's description of the switch still holds (UI review)
- [x] The change's record links the PRD section it implements — ## Why: the todo item from code review F2-1 of 2026-12-06-m-escape-learns-twice
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: pressing Escape with a modifier in an app triggers that app's own command (TextEdit's completion list), so the tests drive it instead: `escape_switch.rs` through the C ABI, `KeyProcessorTests` through the shell's key path with the switch off, and `LearnedWordsTests` from a saved setting through `AppState` to the engine; `scripts/test-shell.sh` passes and `make app` builds

## Review

**What fired:** Code (`## Public Surface` adds the export `vietkey_set_escape_restores`) and UI (the diff touches `macos/Sources`). Risk is low, so both ran without asking.

**Code, round 1.** The built-in `code-review` (high). A first run was pointed at the base commit and reviewed #71 instead of this diff; its findings on main are ticketed in todo (a Backspace makes the next letter allocate; allocation-check gaps and a name clash). The run on this diff found no bugs, and two lows, both fixed:
- CR1-1, low: the Escape branch's comment didn't mention the switch. Fixed.
- CR1-2, low: an extra blank line where `vietkey_end_word` was removed. Fixed.

Verdict: PASS.

**UI, round 1.** `sdlc:ui-reviewer` PASS, no findings. It checked that the toggle, a relaunch and a settings backup restore all reach the engine through `setEscapeRestores` or `AppState`'s launch, and that the footer copy and README still describe the switch.

**Deviations:** one, a test change. `escape_switch.rs` dereferenced a null `vietkey_escaped_keys()`. It was fixed, then seen failing at Base again.

**Lessons filed:** none.
