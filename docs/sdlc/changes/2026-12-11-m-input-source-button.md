# Settings → General offers to add the Rustkey input source

## Why

**Request (verbatim):** "đi lần lượt từng mục đi", for the todo item "Settings → General: a button 'Add the Rustkey input source…' that opens Keyboard → Text Input → Edit…, with one line on why (macOS lists the source only after the user adds it or logs out)". Asked how it should show, the user chose "Chỉ hiện khi chưa thêm": the row shows only while the source isn't added.

The Rustkey input source (decisions/input-method-for-chromium.md) types in Chrome, Cốc Cốc and Edge without a flash, but macOS keeps it out of the input menu until the user adds it (knowledge/gotchas/input-method-bundle-id.md). Today only the README says how. This change puts that step in Settings, where users look.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A section "Rustkey input source" in General, after App, with the button "Open Keyboard Settings…" and the steps in its footer; shown only while the source isn't enabled | A row that is always there with a status | The user's choice |
| The button opens `x-apple.systempreferences:com.apple.Keyboard-Settings.extension`; the footer names Edit…, +, Vietnamese, Rustkey and Add | Opening the Edit… sheet itself | macOS offers no link to the sheet |
| "Added" means TIS reports the source enabled (`kTISPropertyInputSourceIsEnabled`) | Selected | Added is what the step does; the user picks it in the input menu after. `TISEnableInputSource` from code leaves it disabled (the gotcha), so the flag shows what the user did |
| `AppState` gets the reading through an injected closure; Settings reads it once when its window is built (before the first fit) and whenever the window becomes key, as for the login item | Reading at launch; reading only while General is the selected tab | Launch stays as it is, and AppState and its tests don't touch TIS. Reading before the first fit sizes a window that opens straight on General (UI review UI-1, UI-4) |
| No Rustkey source listed counts as added | Offering steps that can't work | After a failed install the steps can't succeed and the section would never go (UI review UI-3) |

## Acceptance criteria

- **AC-001** — General shows the "Rustkey input source" section, with "Open Keyboard Settings…" and the steps, while the source isn't added, and the window fits the pane.
- **AC-002** — Once the source is added and the Settings window becomes key again, the section is gone and the window refits.
- **AC-003** — Nothing reads the input source until the Settings window opens; it is read once as the window is built, before its first fit, and again each time the window becomes key.
- **AC-004** — The button opens System Settings → Keyboard, and the section's text has Vietnamese.
- **AC-005** — The section shows only for a source macOS lists but keeps disabled; with no Rustkey source listed at all (a failed install, someone else's bundle), there's nothing to add and it doesn't show.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsWindowTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o .sdlc/.work/settings-tests && .sdlc/.work/settings-tests` |
| AC-002 | macos/Tests/SettingsWindowTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o .sdlc/.work/settings-tests && .sdlc/.work/settings-tests` |
| AC-003 | macos/Tests/SettingsWindowTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o .sdlc/.work/settings-tests && .sdlc/.work/settings-tests` |
| AC-005 | macos/Tests/InputMethodInstallTests.swift › main | `mkdir -p .sdlc/.work && swiftc -O macos/Sources/System/InputMethodInstall.swift macos/Sources/Input/InputRoute.swift macos/Tests/InputMethodInstallTests.swift -framework Carbon -o .sdlc/.work/install-tests && .sdlc/.work/install-tests` |
| AC-004 | macos/Tests/SettingsWindowTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Tests/SettingsWindowTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o .sdlc/.work/settings-tests && .sdlc/.work/settings-tests` |

## Must never break

- Rustkey never enables or selects the input source itself beyond the one-time offer it makes today.
- Settings is still built only when opened; nothing new runs at launch or while idle.
- A General pane that changes height refits the window (recurring defect).

## Out of scope

- Telling the user to select the source in the input menu once it is added.
- Any change to the input method or routing.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (the Rustkey input source), design-system.md (General's sections, the new section, the fixed term Nguồn đầu vào), CHANGELOG Unreleased, todo.md; no data flow changed
- [x] The change's record links the PRD section it implements — n/a: the input source amends prd §2.2 through knowledge/decisions/input-method-for-chromium.md, which Why links; this change only adds the Settings step
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: on this Mac the source is already added, so the section correctly stays hidden; SettingsWindowTests builds General with the source not added and checks both window heights; the app builds

## Review

**What fired:** UI (the diff touches `areas.ui`). Security and Code didn't fire (low risk, Public Surface none). Run without asking: low risk.

**UI review (`sdlc:ui-reviewer`).** Round 1: **FAIL — UI-1, UI-2, UI-3.**
- UI-1 (high): the source was read when the window became key on any tab, against AC-003 as first written.
- UI-2 (medium): the header said "Nguồn nhập" where macOS says "Nguồn đầu vào".
- UI-3 (medium): the section showed when no Rustkey source was installed at all.
- UI-4 (unconfirmed): a window opening straight on General might jump.
- Lows: UI-6 (Vietnamese footer wording), UI-7 (General's sections list in design-system.md).

Fixes, each test first where code changed:
- Settings reads the source once as its window is built, before the first fit, and each time it becomes key. AC-003 was reworded to say so, and the user accepted that (trust anchor). This also settles UI-4.
- `isAdded(enabled:)` counts no listed source as added (AC-005, InputMethodInstallTests).
- "Nguồn đầu vào Rustkey", the reworded footer, and the sections list.

UI-5 (the focused button vanishes, with no announcement) and UI-8 (the section can't be dismissed) are left as they are: they follow from the user's chosen design. The reviewer's proposed fixed term "Nguồn đầu vào" was accepted by the user and added.

Round 2: **PASS.** Every round 1 finding is gone, and the fixes added nothing. R2-1 (a stale doc comment) is fixed. R2-2 (a test failure message saying "General" where the read now happens as Settings opens) is left as is: the test's checks are right.

**Lessons filed:** None.
