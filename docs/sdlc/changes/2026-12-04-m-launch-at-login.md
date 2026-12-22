# Rustkey opens at login

## Why

**Request (verbatim):** "Does this app start when login or not? if not add this function." (audit item 2: launch at login, an SMAppService toggle in Settings, on by default.)

Rustkey does not start at login today: nothing registers it, and Settings has no option. After every restart Vietnamese typing is gone until the user opens the app by hand, which reads as "the input method broke". This makes an installed Rustkey start with the session, and lets the user turn that off.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `SMAppService.mainApp` (macOS 13+, the app's minimum) | A LaunchAgent plist, the deprecated `SMLoginItemSetEnabled` helper | The system API needs no helper bundle and shows Rustkey in System Settings → Login Items, where the user can see and remove it |
| On by default: the first launch registers once, only when the app runs from `/Applications` or `~/Applications` | Registering wherever it runs | A copy opened from the DMG, Downloads (App Translocation) or a build folder would leave a login item pointing at a path that goes away |
| After that first registration the system's status is the truth; Rustkey never registers again by itself | Re-registering at each launch | A user who removes Rustkey in System Settings, or turns the toggle off, must not see it come back |
| The toggle reads the system status when Settings opens | Caching our own flag | The user can change it in System Settings while Rustkey runs |
| `LoginItem` holds the three system calls as closures | Calling `SMAppService` straight from `AppState` | The tests must never register the test binary as a login item; the closures are the seam, with one live value |

## Acceptance criteria

- **AC-001** Given a first launch from `/Applications/Rustkey.app` or `~/Applications/Rustkey.app`, then Rustkey registers itself to open at login.
- **AC-002** Given a first launch from anywhere else (the DMG, a build folder, a translocated copy), then nothing is registered.
- **AC-003** Given the user turned Open at login off (or removed it in System Settings), when Rustkey launches again, then it does not register itself again.
- **AC-004** Given Settings → General, when the user turns Open at login on or off, then Rustkey registers or unregisters, and the toggle shows the system's answer, including "needs approval".
- **AC-005** Given macOS refuses the registration, then the toggle stays off and General says why in one line; a later success clears it.
- **AC-006** Given the status changed in System Settings while Rustkey ran, when General is shown, then the toggle shows the current status.
- **AC-007** Settings → General shows a Startup section with an "Open at login" toggle, its footer, and, while approval is pending, a button that opens Login Items settings.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/LoginItemTests.swift › firstLaunchFromApplicationsRegisters | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources macos/Tests/Support/FakeLoginItem.swift $test_support macos/Tests/LoginItemTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/login-item-tests && rust/target/login-item-tests` |
| AC-002 | macos/Tests/LoginItemTests.swift › firstLaunchElsewhereDoesNotRegister | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources macos/Tests/Support/FakeLoginItem.swift $test_support macos/Tests/LoginItemTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/login-item-tests && rust/target/login-item-tests` |
| AC-003 | macos/Tests/LoginItemTests.swift › aTurnedOffItemStaysOff | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources macos/Tests/Support/FakeLoginItem.swift $test_support macos/Tests/LoginItemTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/login-item-tests && rust/target/login-item-tests` |
| AC-004 | macos/Tests/LoginItemTests.swift › theToggleRegistersAndShowsTheSystemStatus | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources macos/Tests/Support/FakeLoginItem.swift $test_support macos/Tests/LoginItemTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/login-item-tests && rust/target/login-item-tests` |
| AC-005 | macos/Tests/LoginItemTests.swift › aRefusedRegistrationStaysOffWithAReason | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources macos/Tests/Support/FakeLoginItem.swift $test_support macos/Tests/LoginItemTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/login-item-tests && rust/target/login-item-tests` |
| AC-006 | macos/Tests/LoginItemTests.swift › refreshReadsTheCurrentStatus | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources macos/Tests/Support/FakeLoginItem.swift $test_support macos/Tests/LoginItemTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/login-item-tests && rust/target/login-item-tests` |
| AC-007 | manual | SwiftUI content has no test seam here; checked by hand in the built app's Settings → General |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README Install and "Menu bar and Settings"; design-system.md Layout (the Startup section)
- [x] The change's record links the PRD section it implements — [prd.md §1.3](../prd.md#13-mục-tiêu-chất-lượng) ("the user never has to think about the input method") and §7 Swift Shell
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the General pane rendered offscreen in its enabled, awaiting-approval and refused states and checked by eye; the live SMAppService registration was not run here, since it would add a login item on this Mac (check it on the first install from /Applications)

## Must never break

- No test run registers anything with the system (`AppState`'s default `LoginItem` does nothing).
- The Settings window is still built only when opened (memory budget, Constitution § IV).

## Failure modes

- The app is opened from a path that will disappear → AC-002.
- The user removed it in System Settings → AC-003, AC-006.
- macOS refuses or needs approval → AC-004, AC-005.

## Out of scope

- Moving the app into `/Applications` for the user.

## Review

- **Recommended and chosen:** code (Public Surface: config key `rustkey.loginItemOffered`) and UI (the diff touches `macos/Sources`); chosen by the trigger list, not asked (low risk)
- **Verdicts:** code → `code-reviewer-r1.md` FAIL (CR-1, CR-3 high; CR-2, CR-4–7 bugs), `code-reviewer-r2.md` FAIL (CR2-1), `code-reviewer-r3.md` PASS (round 3 granted by the user at the review cap); UI → `ui-reviewer-r1.md` FAIL (UI-1–3), `ui-reviewer-r2.md` PASS (UI-6, UI-7 fixed after)
- **Fixed:** the window refits when the Startup rows change and re-reads the status when it becomes key (CR-1/UI-1, CR-7; `theWindowRefitsAndRefreshes`); the first registration is tried once and a refusal is shown (CR-3, CR2-1; `aFailedFirstRegistrationIsNotRetried`, `aRefusedFirstRegistrationSaysWhy`); refusals name what was asked, add or remove (CR-2/UI-4, CR2-2/UI-6; `aRefusedRemovalIsExplained`, `theFooterNamesWhatTheUserAskedFor`); a copy outside Applications cannot turn it on (CR-4, CR2-3; `theToggleNeverRegistersAnUninstalledCopy`, `anUninstalledCopyCannotTurnItOn`); awaiting approval shows as off (CR-5; `approvalPendingShowsAsOff`); a stale refusal clears when the status moves (CR-6/UI-3; `aSystemChangeClearsAStaleRefusal`); the design-system entry (UI-2); the update observer's comments moved back to it (CR3-1)
- **Tickets:** CR-8 — `SMAppService` status and the first registration run synchronously in `AppState.init` before the tap starts; move them off the launch path if login-time XPC stalls show up
- **Drift and manual checks:** test-change `LoginItemTests.swift` (toggle cases use an installed copy; red at Base recorded); the review tests in `LoginItemReviewTests.swift` and their run in `scripts/test-login-item.sh`; AC-007 checked against the code by the UI reviewer and in offscreen renders of the pane; the Run cells became self-contained so `red --at` can run them (accepted by the user)
- **Lessons filed:** [knowledge/gotchas/smappservice-status.md](../../../knowledge/gotchas/smappservice-status.md); two lines in [recurring-defects.md](../recurring-defects.md) (one-time automatic action; pane height without a refit)
