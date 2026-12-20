# A failed Homebrew update says Rustkey wasn't updated

## Why

**Request (queue row Q-004, verbatim):** "Check by hand that a Terminal window with other tabs stays open after Homebrew "Update Now", and consider an echo saying Rustkey wasn't updated when brew fails."

It comes from the UI review of [2026-12-11-s-brew-update-no-prompt](2026-12-11-s-brew-update-no-prompt.md) (todo.md). When `brew update` or `brew upgrade` fails, the script "Update Now" opens in Terminal stops and leaves the window open on Homebrew's error. Nothing in the window says, in plain words, that Rustkey is still on the old version. Homebrew's output is long, and its last line may be any warning.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The script runs `if ! { brew update && brew upgrade --cask rustkey; }; then echo; echo '<line>'; exit 1; fi`, then `open -b dev.rustkey.app \|\| exit` | `cmd && open \|\| { echo …; exit; }`; `if ! cmd1 && cmd2` | The first prints "not updated" when only the reopen fails. In sh, `!` negates only the first command of `a && b`, so the second would never report a failed upgrade |
| The line is in English, with a typographic apostrophe and no `'`: "Rustkey wasn’t updated. The error from Homebrew is above." | Translating it through Localizable.strings | It sits in a single-quoted shell string next to Homebrew's English output and the English `$ brew …` echo; design-system.md § Language names the exception |
| The script exits with status 1 | Keeping brew's own status | Terminal only shows that the process ended. The status isn't read anywhere |
| The hand check of a window with other tabs stays with the owner (todo.md keeps it) | Driving Terminal tabs from a script | That needs Accessibility keystrokes on the owner's Mac. Automating a second tab was unreliable before (todo.md) |

## Acceptance criteria

- **AC-001**: The update script is run with `brew update` passing and `brew upgrade` failing. It ends with a blank line and then "Rustkey wasn’t updated. The error from Homebrew is above.", exits with a nonzero status, doesn't reopen Rustkey and doesn't close the window.
- **AC-002**: README, design-system.md and CHANGELOG say that a failed update leaves a line saying Rustkey wasn't updated.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/UpdateCheckTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -framework Security -o .sdlc/.work/update-check-tests && .sdlc/.work/update-check-tests` |
| AC-002 | manual | Documents are checked by reading them |

## Must never break

- A successful upgrade still reopens Rustkey and closes the window (unless it holds other tabs).
- `HomebrewUpdate.command`, shown for running by hand, is unchanged.
- No Automation (Apple Events) permission prompt.

## Out of scope

- The hand check of a Terminal window with other tabs: it stays in todo.md for the owner.
- Translating the failure line.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md, docs/sdlc/design-system.md (Update flow and § Language), CHANGELOG.md (Unreleased), docs/sdlc/todo.md
- [x] The change's record links the PRD section it implements — n/a: a polish of the update path from [one-update-button](2026-12-11-m-one-update-button.md), which has no PRD section of its own; the queue row is quoted in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the generated script, with brew swapped for a stand-in that fails, run with `sh`: it printed Homebrew's error, a blank line and the failure line, exited 1, and didn't reach the reopen or the close. The Terminal window with other tabs was not tried by hand (still in todo.md for the owner)

## Review

**What fired:** UI (the diff touches `areas.ui`). Security and Code didn't fire.

**UI review round 1 (`sdlc:ui-reviewer`): PASS.** Medium UI-1 (the line is English only): kept English, and design-system.md § Language now names the exception. Low UI-2: the line uses a typographic apostrophe ("wasn’t") like the rest of the copy, still with no `'` to break the shell quotes.

**Found while building:** in sh, `! a && b` negates only `a`, so the check wraps the brew command in braces. The test's stand-in passes `brew update` and fails the upgrade, which catches this.

**Lessons filed:** none.
