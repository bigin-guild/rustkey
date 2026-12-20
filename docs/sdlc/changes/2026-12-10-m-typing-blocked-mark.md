# The menu bar mark shows when Rustkey can't type, and Secure Input names its app

## Why

**Request (verbatim):** "user report lỗi secure input này dù không có ô nhập mật khẩu nào đang mở" (with a screenshot of the menu showing "Secure Input is on — Keys pass through. Turn it off in the app that enabled it."), then: "có, nhưng user sẽ không biết tại sao không gõ được tiếng việt, logo mark cần thêm 1 trường hợp để user nhìn vào thấy là đang có vấn đề, có 1 case khác là user mới cài nhưng chưa cấp quyền accessibility nên cũng không gõ dấu được và thông báo chỉ nằm bên trong menu nên user không biết"

A user's Vietnamese typing stopped. Secure Input was on although no password field was open: another app (a terminal's Secure Keyboard Entry, a password manager, a background browser tab, or `loginwindow` after an unlock) was holding it. Rustkey's check is right (`IsSecureEventInputEnabled()` is system-wide), but the menu doesn't say which app holds it, and nothing outside the menu shows that anything is wrong. A new install without the Accessibility permission has the same problem: the only explanation is inside the menu. This change:

- names the app in the Secure Input notice;
- swaps the mark's `VI`/`EN` box for `!` whenever Rustkey can't type (no Accessibility permission, or Secure Input on), so the user sees the problem without opening the menu.

It implements prd.md §8.1 ("Hiện tên app đang giữ Secure Input trên menu bar kèm hướng dẫn gỡ") and §7's menu bar item.

**The user's words:**
- The mark: "Ô VI/EN đổi thành “!”". It shows in either language and even when the language badge is turned off.
- When asked about the `ioreg` lookup, the user found the key absent on their own Mac. A probe showed that the key exists only while some process holds Secure Input, and that macOS records the responsible app (Orca for a terminal child), not the child process.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The holder's PID is read from the IORegistry root's `IOConsoleUsers`, `kCGSSessionSecureInputPID` of the on-console session, with `IORegistryEntryCreateCFProperty` | Running `ioreg` and parsing its text | No subprocess; the same value, read the same way other tools read it |
| The name is `NSRunningApplication.localizedName`, else the process name (`proc_name`). `com.apple.loginwindow` (or a process named `loginwindow`) gets its own copy: lock the Mac, then unlock it | Showing only the PID or the bundle ID | The user recognizes an app name; a stuck `loginwindow` can't be quit, so it needs a different instruction |
| The holder is looked up on each one-second tick while Secure Input is on, and the menu shows what the last tick saw unless Secure Input is still on when it opens | Looking it up only when the menu opens | Found by hand (AC-011): Terminal's Secure Keyboard Entry lets go as soon as Rustkey's menu takes focus, so a read on open sees nothing (AC-012) |
| A one-second timer reads `AXIsProcessTrusted()` and `IsSecureEventInputEnabled()` (and the holder while it is on) and updates the mark | A notification | macOS posts none for Secure Input; the reads keep the mark within a second of the truth |
| Blocked shows a third template badge, `StatusBadge-blocked.svg`: the RK mark beside a box with `!` cut out. It shows in both languages and even with the language badge off. Without the file, the text is `! VI` / `! EN` | Keeping `VI`/`EN` with a small dot | The user's choice; a dot at 12 pt is easy to miss, and nothing is typed while blocked anyway |
| Accessibility missing wins over Secure Input when both hold | Showing both | Granting the permission is the first thing to do; the menu shows each notice as before |

**Proposals not asked for:** None

## Acceptance criteria

- **AC-001** Given Secure Input is on and held by an app named `iTerm2`, when the menu opens, then the notice reads "Secure Input is on in iTerm2" with the hint "Keys pass through. Turn it off in iTerm2, or quit iTerm2."
- **AC-002** Given Secure Input is held by `loginwindow`, when the menu opens, then the notice reads "Secure Input is stuck on" with the hint "Keys pass through. Lock your Mac, then unlock it."
- **AC-003** Given Secure Input is on but its holder can't be read, when the menu opens, then the notice is the current one: "Secure Input is on" and "Keys pass through. Turn it off in the app that enabled it."
- **AC-004** The holder's PID is taken from the on-console session's `kCGSSessionSecureInputPID`: a session without the key, an off-console session, or a missing or non-numeric value gives no PID.
- **AC-005** While a process holds Secure Input, the live reader returns the PID of a running process that has a name.
- **AC-006** The holder's name is the app's name when there is one, else the process name; the `com.apple.loginwindow` bundle or a process named `loginwindow` is named `loginwindow`.
- **AC-007** Given Accessibility is missing or Secure Input is on, the menu bar item shows the `!` badge in either language, even with the language badge turned off; without the badge file it shows the text `! VI` / `! EN`.
- **AC-008** When the block starts or ends (Secure Input taken or released, the permission granted), the next refresh switches the mark between `!` and the language badge, without the menu being opened.
- **AC-009** While blocked, VoiceOver reads the item as "Rustkey: Secure Input is on" or "Rustkey: needs Accessibility access" instead of the language.
- **AC-010** Every new string has its Vietnamese copy, shown when the interface is Vietnamese.
- **AC-012** Given an app held Secure Input at the last refresh and let go of it when the menu took focus (Terminal's Secure Keyboard Entry does), when the menu opens, then it still shows the notice naming that app.
- **AC-011** By hand: with Terminal's Secure Keyboard Entry on, the mark shows `!` and the menu names Terminal; turning it off brings `VI` back within a second.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/MenuTests.swift › secureHolderFailures | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Tests/MenuTests.swift -L rust/target/release -lrustkey_ffi -o .sdlc/.work/menu-tests && .sdlc/.work/menu-tests` |
| AC-002 | macos/Tests/MenuTests.swift › secureHolderFailures | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Tests/MenuTests.swift -L rust/target/release -lrustkey_ffi -o .sdlc/.work/menu-tests && .sdlc/.work/menu-tests` |
| AC-003 | macos/Tests/MenuTests.swift › secureHolderFailures | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Tests/MenuTests.swift -L rust/target/release -lrustkey_ffi -o .sdlc/.work/menu-tests && .sdlc/.work/menu-tests` |
| AC-004 | macos/Tests/SecureInputOwnerTests.swift › consoleUsersFailures | `mkdir -p .sdlc/.work && swiftc -O macos/Sources/System/SecureInputOwner.swift macos/Tests/SecureInputOwnerTests.swift -framework AppKit -framework IOKit -o .sdlc/.work/secure-input-owner-tests && .sdlc/.work/secure-input-owner-tests` |
| AC-005 | macos/Tests/SecureInputOwnerTests.swift › liveFailures | `mkdir -p .sdlc/.work && swiftc -O macos/Sources/System/SecureInputOwner.swift macos/Tests/SecureInputOwnerTests.swift -framework AppKit -framework IOKit -o .sdlc/.work/secure-input-owner-tests && .sdlc/.work/secure-input-owner-tests` |
| AC-006 | macos/Tests/SecureInputOwnerTests.swift › namingFailures | `mkdir -p .sdlc/.work && swiftc -O macos/Sources/System/SecureInputOwner.swift macos/Tests/SecureInputOwnerTests.swift -framework AppKit -framework IOKit -o .sdlc/.work/secure-input-owner-tests && .sdlc/.work/secure-input-owner-tests` |
| AC-007 | macos/Tests/MenuIconTests.swift › blockedFailures | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/StatusMark.swift macos/Tests/MenuIconTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -o .sdlc/.work/menu-icon-tests && .sdlc/.work/menu-icon-tests` |
| AC-008 | macos/Tests/MenuIconTests.swift › observationFailures | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/StatusMark.swift macos/Tests/MenuIconTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -o .sdlc/.work/menu-icon-tests && .sdlc/.work/menu-icon-tests` |
| AC-009 | macos/Tests/MenuIconTests.swift › titleFailures | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/StatusMark.swift macos/Tests/MenuIconTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -o .sdlc/.work/menu-icon-tests && .sdlc/.work/menu-icon-tests` |
| AC-010 | macos/Tests/LocalizationTests.swift › vietnameseCopy | `sh scripts/test-localization.sh vi && sh scripts/test-localization.sh en && sh scripts/test-localization.sh coverage` |
| AC-012 | macos/Tests/MenuIconTests.swift › menuSnapshotFailures | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/StatusMark.swift macos/Tests/MenuIconTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -o .sdlc/.work/menu-icon-tests && .sdlc/.work/menu-icon-tests` |
| AC-011 | manual | Needs a real Secure Input holder (Terminal's Secure Keyboard Entry) and the menu bar of a running signed build |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (install, Menu bar), design-system.md (status item, VoiceOver label, Secure Input wordings), CHANGELOG Unreleased, knowledge gotcha; no privacy claim changes (a PID and an app name are read, no typed text, no connection)
- [x] The change's record links the PRD section it implements — Why cites prd.md §8.1 and §7
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the built Rustkey.app with Terminal's Secure Keyboard Entry: the mark showed `!`, the menu named Terminal, and turning it off brought the language badge back (second try, after the AC-012 fix; confirmed by the user)

## Must never break

- While Secure Input is on, every key still passes through untouched; this change only reads the state and names its holder.
- Reading the holder reads a PID and an app or process name, never typed text, and opens no connection (constitution §III).
- When nothing blocks typing, the mark is exactly as before: the `VI`/`EN` badge, or the text `VI`/`EN` with the badge turned off.
- The status item stays a template image, so the menu bar tints it for light, dark and the highlighted item.

## Failure modes

- The IORegistry read fails, or the holder quits between the PID read and the name lookup → the generic notice (AC-003, AC-004).
- The badge file is missing from the bundle → the text `! VI` / `! EN` (AC-007), and `scripts/test-menu-icon.sh` checks that the built bundle carries it.

## Out of scope

- Turning Secure Input off for the user: only the app that enabled it can.
- A notification or alert when typing becomes blocked; the mark and the menu carry it.
- Letting the input method type while Secure Input is on: macOS still hands an input method its keys then, but constitution §III requires every key to pass through. The user chose to do it next, as its own change that starts with amending §III.

## Review

- **Recommended and chosen:**
  - **Code:** the diff has 8 source files and 362 added lines.
  - **UI:** the diff touches `areas.ui`.
  - Chosen by the trigger list (low risk, not asked).
- **Verdicts:**
  - The first `code-review high` was given commit `aeee9b2` as its target, so it reviewed the previous change and not this one. It was run again on this change's diff. That run → `.sdlc/.work/findings/2026-12-10-m-typing-blocked-mark/code-reviewer-r1.md` → PASS, no findings.
  - UI → `.sdlc/.work/findings/2026-12-10-m-typing-blocked-mark/ui-reviewer-r1.md` → PASS, no high.
- **Fixed** (the UI review's mediums, before Ship):
  - **M1:** the Vietnamese spelling is now "khóa máy rồi mở khóa", as macOS writes it.
  - **M2:** the named-app hint names "Nhập liệu bảo mật" instead of "nó".
  - **M3:** design-system.md now describes the blocked VoiceOver labels and the three Secure Input wordings.
  - **M4:** the gap between the `!` bar and its dot is widened from 19 to 33 units (about 1 pt at 12 pt), and the dot is as wide as the top of the bar.
  - M1 and M2 are proven by `LocalizationTests` (a test-change deviation, red again at Base).
- **Tickets:**
  - The misdirected code review found one problem in code this change didn't touch: `UpdateInstall.runningTeam()` may validate the whole bundle's resources on the main thread (`SecCodeCheckValidity` without `kSecCSDoNotValidateResources`) when the menu opens while an update is on offer.
  - UI low: a long app name makes the hint line wide, since menu items never wrap. AC-001 fixes the wording, so it stays.
  - UI proposal: add "khóa máy / mở khóa" to design-system.md's fixed Vietnamese terms.
- **Drift and manual checks:**
  - Deviation: the `LocalizationTests.swift` test-change above.
  - AC-011 was tried by hand with Terminal's Secure Keyboard Entry and the built app:
    - **First try:** the mark showed `!`, but the menu had no Secure Input line. A probe logging Secure Input five times a second showed that Terminal lets go of it as soon as Rustkey's menu takes focus.
    - **Fix:** back to Build, test first (AC-012 `menuSnapshotFailures`, with a test-change deviation for `MenuIconTests.swift`, red again at Base). `TypingBlockMonitor` keeps what its last refresh saw, and the menu no longer refreshes on open.
    - **Second try:** passed (confirmed by the user).
  - Round 2: `sdlc:code-reviewer` → `.sdlc/.work/findings/2026-12-10-m-typing-blocked-mark/code-reviewer-r2.md` → PASS, lows only. Tickets from it:
    - **L1:** the snapshot is up to 1 s old, and the mark may flicker after the menu closes over Terminal.
    - **L2:** the holder's name is looked up every second while Secure Input is on; the PID alone could be read each tick and the name resolved only when the PID changes.
    - **L3:** `MenuBar` isn't compiled into any test, so a refresh put back into `menuNeedsUpdate` would pass every test.
  - The ioreg probe in Define showed the PID is the responsible app's, which AC-005's live test allows for.
- **Lessons filed:** [knowledge/gotchas/secure-input-holder.md](../../../knowledge/gotchas/secure-input-holder.md)
