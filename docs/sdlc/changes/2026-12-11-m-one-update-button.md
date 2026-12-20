# One Update button for DMG and Homebrew installs

## Why

**Request (verbatim):** "không, tao muốn 1 nút update cho cả hai trường hợp, dù là cài từ dmg hay brew, khi check for update nếu có version mới thì hiện button update cho cả 2 trường hợp và chỉ cần nhấn button update thì app sẽ tự biết là dùng cách nào". Asked how a Homebrew copy should run brew, the user picked "Mở Terminal tự chạy": Terminal opens and runs the command by itself.

Today a Homebrew copy that finds a newer version shows a "Download" link (which leads to the DMG, the wrong way for a cask install) and below it a footer with the brew command, "Copy Command" and "Update in Terminal". A DMG copy shows "Update Now" with a "Download" link beside it. This change gives every copy that can update itself one button, "Update Now", and the app works out which way to update: an in-place install for a DMG copy, `brew update && brew upgrade --cask rustkey` in Terminal for the cask's copy. It builds on prd.md §9 (the update check and the one-click update, 2026-12-10-m-one-click-update.md) and adds no network request of Rustkey's own.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A Homebrew copy's Update opens the existing `Rustkey Update.command` script in Terminal (`HomebrewUpdate.writeScript`), which runs the brew command and reopens Rustkey | Running `brew` hidden from Rustkey | The user's choice. The cask quits Rustkey during the upgrade, so a hidden child couldn't report its result, and Rustkey starting a networked process would need constitution §III amended |
| The route (`UpdateInstall.route`) still decides: `.install` → in-place install, `.homebrew` → Terminal, `.download` → no Update button, the Download link stays | A Download link for every copy | A copy on a read-only volume, translocated, or with no team can't replace itself, and it isn't a cask copy |
| The Download link shows only for a `.download` copy and after a failed in-place install | Download beside Update Now | One button for whoever can update; the link is the fallback when updating isn't possible |
| Terminal failing to open → "Couldn't open Terminal. Run brew update && brew upgrade --cask rustkey in Terminal yourself.", announced; Update stays enabled for another try | Keeping the Copy Command button for this case | The footer is gone as asked; the message still holds the command |
| After Terminal opens, the offer stays as it was (Update enabled) | A "running in Terminal" state | Rustkey can't see brew's progress; brew quits and reopens it on success, and the user can click again if they closed Terminal |
| The footer view, `HomebrewUpdate.prompt` and the strings only it used ("Installed with Homebrew?", "Copy Command", "Copied", "Update in Terminal", the old Terminal failure text) are deleted | Leaving them unused | Constitution §V |

## Acceptance criteria

- **AC-001** — A Homebrew copy that finds a newer version shows "Update Now" and no Download link in Settings → General, and the menu offers "Update to Rustkey <version>"; clicking either opens the brew script in Terminal once and never starts the in-place install.
- **AC-002** — If Terminal can't open the script, the result reads "Couldn't open Terminal. Run brew update && brew upgrade --cask rustkey in Terminal yourself." and is announced; "Update Now" stays enabled and a second click tries again; still no Download link.
- **AC-003** — A DMG copy that can replace itself shows "Update Now" with no Download link beside it; clicking it runs the in-place install and never Terminal; after a failed install only the Download link remains.
- **AC-004** — A copy that can't update itself (`.download` route) shows no Update button; it shows the Download link and the menu's "Download Rustkey <version>", and nothing is installed or run.
- **AC-005** — The "Installed with Homebrew?" footer, "Copy Command" and "Update in Terminal" no longer appear in Settings → General.
- **AC-006** — README, design-system.md and the Vietnamese strings describe the one button.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/UpdateCheckTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -framework Security -o .sdlc/.work/update-check-tests && .sdlc/.work/update-check-tests` |
| AC-002 | macos/Tests/UpdateCheckTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -framework Security -o .sdlc/.work/update-check-tests && .sdlc/.work/update-check-tests` |
| AC-003 | macos/Tests/UpdateCheckTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -framework Security -o .sdlc/.work/update-check-tests && .sdlc/.work/update-check-tests` |
| AC-004 | macos/Tests/UpdateCheckTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -framework Security -o .sdlc/.work/update-check-tests && .sdlc/.work/update-check-tests` |
| AC-005 | manual | A removed view has no state a test can read; checked by building Settings → General by hand with an offer on a Homebrew copy |
| AC-006 | manual | Documents are checked by reading them |

## Must never break

- Nothing downloads, installs or runs unless the user clicks "Update Now" or the menu's update item; the daily check only checks.
- A Homebrew install is never replaced in place by Rustkey itself.
- The brew script still runs `brew update && brew upgrade --cask rustkey` and reopens Rustkey.
- Settings is still built only when opened; deciding the route still waits until a newer version is on offer.

## Out of scope

- Running brew hidden from the user, or showing brew's progress in Settings.
- Updating a copy that can't replace itself (it keeps the Download link).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (Install), design-system.md (menu and Updates), CHANGELOG Unreleased, Vietnamese strings; no new data flow, so the privacy text is unchanged; the website FAQ waits for the release (todo.md)
- [x] The change's record links the PRD section it implements — Why cites prd.md §9
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: an end-to-end try needs an older installed build and a newer published release and cask; `UpdateCheckTests` builds Settings → General with a Homebrew offer, `make test-shell` passes in full and `scripts/build.sh` builds the app; the user tries it on the release that ships this

## Review

**What fired:** UI only (the diff touches `areas.ui`, `macos/Sources/**`). Security didn't fire (low risk, no new request or input path: the brew script and its Terminal launch already existed). Code didn't fire (Public Surface none, 3 source files, under 300 lines). Run without asking: low risk.

**UI review (`sdlc:ui-reviewer`, round 1): PASS**, no high. The fixes below were bugs in code this change touched, so they were fixed test first, without another round:
- UI-1 (medium): a successful Terminal open re-published `.available`, so VoiceOver read "is available" after the click. Fixed: the offer isn't re-published, and a retry that succeeds isn't announced. The test counts `$status` publishes.
- UI-2 (medium): the failure line's brew command couldn't be selected and wasn't quoted. Fixed: the result text is selectable, and the command is quoted in English and Vietnamese. The test checks the message.
- UI-4 (low): a double click while Terminal was still opening ran brew twice. Fixed: `openingTerminal` disables Update Now until Terminal answers. The test clicks twice.
- UI-5 (low): design-system.md now says what a Homebrew copy shows after Terminal opens.
- UI-3 (medium, ticket): the website FAQ still names "Update in Terminal". The site describes the released app, so the change goes in with the release (todo.md).

**Manual ACs:** AC-005 was checked by the UI reviewer and by `grep`: no footer view, `HomebrewUpdate.prompt`, `showsHomebrewFooter` or their strings are left in the source or `Localizable.strings`. AC-006 was checked by reading README, design-system.md, CHANGELOG and the Vietnamese strings.

**Drift:** `docs/sdlc/todo.md` (UI-3 ticket), and the locked test changed for UI-1, UI-2 and UI-4 (deviation logged, re-recorded red at Base).

**Lessons filed:** None.
