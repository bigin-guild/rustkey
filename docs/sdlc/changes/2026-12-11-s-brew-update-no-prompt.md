# The Homebrew update runs without a prompt and closes its Terminal window

## Why

**Request (verbatim):** "tao vẫn cần phải nhấn y để đồng ý cập nhật bằng brew, có thế tự chọn y rồi đóng terminal sau khi cập nhật không" (I still have to press y to agree to the brew update; can it pick y by itself and close Terminal after updating?)

**Root cause:** Homebrew 7 asks for confirmation before `brew upgrade` downloads and upgrades ("Ask mode is the default"), so the script "Update Now" opens in Terminal stops and waits for a key. `HOMEBREW_NO_ASK` (or `--yes`) turns that off. Once the script ends, the window stays open because Terminal's profile decides what happens when a shell exits, and the default keeps it.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The script exports `HOMEBREW_NO_ASK=1` | `brew upgrade --yes` | An older Homebrew rejects an unknown flag; it ignores an unknown variable |
| After the upgrade and the reopen succeed, the script asks Terminal through `osascript` to close the window whose tab's tty is the script's own | `close front window`; changing the user's Terminal profile | The user may have switched windows while brew ran; the profile is the user's setting for every window. Tried by hand: Terminal closes its own window with no Automation prompt |
| A failed upgrade ends the script there (`|| exit`), and the window stays | Closing it either way | The error has to stay readable |
| `HomebrewUpdate.command`, the line a user runs by hand when Terminal can't open the script, stays as it is | Adding the variable to it | Run by hand, answering the prompt is the user's own choice |

## Acceptance criteria

- **AC-001** — The update script runs `brew update && brew upgrade --cask rustkey` with `HOMEBREW_NO_ASK=1` set, so Homebrew doesn't wait for a key.
- **AC-002** — When the upgrade fails, the script stops there and doesn't reopen Rustkey or close the window.
- **AC-003** — When the upgrade and the reopen succeed, the script closes the Terminal window it runs in, picked by its tty, not the front window, and only when that window has no other tab. The close waits in the background for the shell to exit, so Terminal doesn't ask to terminate running processes.
- **AC-004** — README, design-system.md and CHANGELOG say the window closes on its own after a successful update.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/UpdateCheckTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -framework Security -o .sdlc/.work/update-check-tests && .sdlc/.work/update-check-tests` |
| AC-002 | macos/Tests/UpdateCheckTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -framework Security -o .sdlc/.work/update-check-tests && .sdlc/.work/update-check-tests` |
| AC-003 | macos/Tests/UpdateCheckTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -framework Security -o .sdlc/.work/update-check-tests && .sdlc/.work/update-check-tests` |
| AC-004 | manual | Documents are checked by reading them |

## Must never break

- The script still reopens Rustkey after the cask's upgrade quits it.
- No Automation (Apple Events) permission prompt: Terminal closes its own window.
- A script Terminal can't open still shows the command to run by hand.

## Out of scope

- The command shown for running by hand, and the site's FAQ text, which names only the commands.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md, docs/sdlc/design-system.md, CHANGELOG.md (Unreleased), docs/sdlc/todo.md
- [x] The change's record links the PRD section it implements — n/a: a fix to the update path from one-update-button, which has no PRD section of its own; the request is quoted in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the generated script, with the brew line swapped for a stand-in, opened in Terminal: a success closed its window with no prompt and no Automation dialog; a failure kept its window open. The window-with-other-tabs case was not tried by hand (ticket in todo.md)

## Review

**What fired:** UI (the diff touches `areas.ui`). Security and Code didn't fire.

**UI review round 1 (`sdlc:ui-reviewer`): PASS.** Medium UI-1 fixed test first: the script closed the whole window even when the `.command` opened as a tab beside the user's other tabs; it now closes only a window with one tab. Low: CHANGELOG no longer quotes Homebrew's prompt text. Low (an `echo` when brew fails) left as a ticket in todo.md, being outside the spec.

**UI review round 2 (closing check): PASS.** The fix is in, with no new bug. Its one low (README and design-system.md didn't mention the other-tabs case) is fixed.

**Found while building:** the first close attempt left a "terminate running processes: sh, osascript?" dialog, and Terminal's scripting lists closed windows whose tabs can't be read; the close now runs in the background after the shell exits and skips those windows.

**Lessons filed:** none.
