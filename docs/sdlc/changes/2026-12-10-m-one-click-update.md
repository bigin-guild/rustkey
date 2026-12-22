# One-click update for DMG installs

## Why

**Request (verbatim):** "Hiện tại update bằng brew thì khá là tiện rồi, nhưng cách cài dmg và update vẫn chưa tiện, phải download và cài lại, có cách nào tốt hơn không kiểu auto update cho user non tech ấy" — then, after the options were laid out: "ok làm cách 2 đi" (approach 2: a small updater of our own on top of the existing update check, no Sparkle).

Homebrew users update with one command, but people who installed from the DMG (most non-technical users) must open the release page, download the DMG, quit Rustkey, drag the app over the old one and reopen it. Today `UpdateChecker` (`macos/Sources/App/UpdateCheck.swift`) already knows when a newer version exists; it stops at a "Download" link. This change lets that user click **Update Now** once: Rustkey downloads the release's DMG, checks that Apple's code signature says it is ours, swaps the app in place and reopens. It serves prd.md §9's privacy promise by keeping the new request user-started, fixed and described, and it amends constitution §III to allow it.

**The user's words:** "auto update cho user non tech"; approach 2 chosen over Sparkle; user-initiated only (no silent background install), Homebrew installs keep the brew path, and §III is amended for the one extra download request.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Our own installer in a new `macos/Sources/App/UpdateInstall.swift`, driven by the existing `UpdateChecker`'s `.available(version)` | Sparkle 2 | No dependency, no framework or XPC services to embed in a `swiftc`-only build, no EdDSA keys or appcast; constitution §V. Apple's code signature gives the same authenticity check Sparkle's EdDSA does |
| One click installs; nothing downloads or installs without it | A silent background install after the daily check | An input method relaunching mid-sentence loses the user's word; §III keeps every request user-started. The daily check only announces |
| Download `https://github.com/bigin-guild/rustkey/releases/download/v<version>/Rustkey.dmg`, the URL built from the parsed version (`UpdateStatus.available`), following GitHub's redirect to its release-asset host | `browser_download_url` or any URL from the API reply; a second release asset (zip) | Nothing from the network becomes a URL as-is, as today. The DMG is the asset `scripts/release.sh` already uploads, signed and notarized, so the release process doesn't change |
| The request: one ephemeral-session `GET`, headers `User-Agent: Rustkey`, `Accept: application/octet-stream`, `Accept-Language: en`, no cookies, no body, 120 s timeout, refused past 200 MB | Default `URLSession` | Same privacy shape as the check (knowledge/gotchas/urlsession-implicit-headers.md: the system adds `Accept-Language` unless pinned) |
| Trust: the DMG and then the staged `Rustkey.app` must each pass `SecStaticCodeCheckValidity` (strict, all architectures, nested code) against `anchor apple generic and certificate leaf[subject.OU] = "<team>" and notarized`, the app also `identifier "dev.rustkey.app"`, where `<team>` is the **running** app's Team ID (`SecCodeCopySelf`); and the app's `CFBundleShortVersionString` must equal the offered version | Trusting HTTPS alone; a Team ID hard-coded in source | HTTPS proves only the host. The running app's own team pins "same publisher" without a constant to keep in sync; a copy with no team (ad-hoc dev build) can't update itself (AC-008). The version check refuses an older signed build served under a newer tag |
| The DMG is verified before `hdiutil attach -nobrowse -readonly -noautoopen -mountpoint <temp>`, and the app is verified **after** it is copied out to a staging folder beside the installed app | Verifying only inside the mounted image | Verifying the DMG first keeps an unsigned image away from the disk-image parser; verifying the staged copy checks the exact bytes that get installed (no gap between check and use) |
| Install by `renamex_np(staged, installed, RENAME_SWAP)` in the installed app's own folder, then delete the old copy, then relaunch with the existing `Relaunch.restart` | Delete then copy; `FileManager.replaceItemAt` | The swap is one atomic rename on the same volume: a kill at any moment leaves a whole app at the path, old or new. The staging folder is a sibling so the swap never crosses volumes |
| Homebrew install = `Caskroom/rustkey` exists under `/opt/homebrew` or `/usr/local` **and** the running copy is where the cask installs it (`/Applications/Rustkey.app` or `~/Applications/Rustkey.app`): no Update Now, today's Download link and Homebrew footer | Updating cask installs in place; treating the whole Mac as Homebrew whenever a Caskroom exists | Replacing the app under Homebrew leaves `brew` believing the old version is installed. The hand test showed a Mac-wide check hides Update Now from a DMG copy run elsewhere; the user chose to check the running copy (2026-12-10) |
| Without Homebrew, the Homebrew footer is hidden when Update Now shows | Showing both | "Installed with Homebrew?" next to "Update Now" asks a non-technical user a question that doesn't apply to them |
| The menu item reads "Update to Rustkey <version>" when Update Now is possible; clicking it starts the update and opens Settings → General, where the progress shows | Opening Settings only (two clicks); a menu-only flow with no progress | One click, still user-started, and the progress and any failure have a place to show |
| Accessibility permission and the input method | Extra code | Same Developer ID signature and bundle ID keep the TCC grant; on relaunch `installInputMethod()` already copies the newer `RustkeyInputMethod.app` |
| §III amended (v1.6.0): a click on Update Now (or its menu item) MAY send that one download `GET` (and follow GitHub's redirect) | — | The owner chose it in this request |

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** Given a check found a newer version and this copy can update itself (not Homebrew, a writable install folder and bundle, signed with a Developer ID team), Settings → General shows a `Button` "Update Now" ("Cập nhật ngay") before the "Download" link, with no Homebrew footer, and the menu's update item reads "Update to Rustkey <version>" ("Cập nhật lên Rustkey <version>") and starts the same update.
- **AC-002** prd.md §9: Clicking "Update Now" sends exactly one `GET` to `https://github.com/bigin-guild/rustkey/releases/download/v<version>/Rustkey.dmg` (built from the parsed version), carrying on the wire only `User-Agent: Rustkey`, `Accept: application/octet-stream`, `Accept-Language: en` and what the HTTP stack adds, with no cookies and no body; showing Settings, a check, or the daily check sends no download request.
- **AC-003** While updating, General shows "Downloading Rustkey <version>…" then "Installing Rustkey <version>…", and "Update Now" and "Check for Updates…" are disabled, so a second click (or the menu item) starts nothing.
- **AC-004** A downloaded disk image or app is refused, and nothing is installed, when it is unsigned, ad-hoc signed, signed by a different team, not notarized, not `dev.rustkey.app`, or reports a version other than the one offered.
- **AC-005** After both checks pass, the app at the installed path is swapped for the verified copy in one atomic rename, the old copy and the temporary files are removed, and Rustkey relaunches from the same path.
- **AC-006** Any failure (network error, a non-200 reply, a download over 200 MB, a mount, copy or swap error, or a refused signature) leaves the installed app unchanged, unmounts the image, removes the temporary files and shows "Couldn't install the update. Download it instead." ("Không cài được bản cập nhật. Hãy tải về để cài.") with the "Download" link, and "Check for Updates…" works again.
- **AC-007** A Homebrew install (`Caskroom/rustkey` under `/opt/homebrew` or `/usr/local`, running from `/Applications/Rustkey.app` or `~/Applications/Rustkey.app`) shows no "Update Now"; it keeps the "Download" link, the Homebrew footer and the menu's "Download Rustkey <version>" as today. A copy run from anywhere else on the same Mac updates itself.
- **AC-008** A copy that can't replace itself shows no "Update Now", only the "Download" link and the menu's "Download Rustkey <version>": its folder or bundle isn't writable, it runs from a read-only volume or App Translocation, or the running app has no Developer ID team.
- **AC-009** manual: constitution §III (v1.6.0), README's Privacy and install sections, prd.md §9 and design-system.md describe the download request and the Update Now flow; in a Developer ID-signed build of an older version, a real click on "Update Now" against GitHub installs the latest release, Rustkey reopens on the new version with Accessibility still allowed and the input method updated.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/UpdateCheckTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $settings_window_sources macos/Tests/Support/LoopbackServer.swift $test_support macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o .sdlc/.work/update-check-tests && .sdlc/.work/update-check-tests` |
| AC-002 | macos/Tests/UpdateInstallTests.swift › main | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/Support/LoopbackServer.swift $test_support macos/Tests/UpdateInstallTests.swift -framework Security -o .sdlc/.work/update-install-tests && .sdlc/.work/update-install-tests` |
| AC-003 | macos/Tests/UpdateCheckTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $settings_window_sources macos/Tests/Support/LoopbackServer.swift $test_support macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o .sdlc/.work/update-check-tests && .sdlc/.work/update-check-tests` |
| AC-004 | macos/Tests/UpdateInstallTests.swift › main | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/Support/LoopbackServer.swift $test_support macos/Tests/UpdateInstallTests.swift -framework Security -o .sdlc/.work/update-install-tests && .sdlc/.work/update-install-tests` |
| AC-005 | macos/Tests/UpdateInstallTests.swift › main | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/Support/LoopbackServer.swift $test_support macos/Tests/UpdateInstallTests.swift -framework Security -o .sdlc/.work/update-install-tests && .sdlc/.work/update-install-tests` |
| AC-006 | macos/Tests/UpdateInstallTests.swift › main | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/Support/LoopbackServer.swift $test_support macos/Tests/UpdateInstallTests.swift -framework Security -o .sdlc/.work/update-install-tests && .sdlc/.work/update-install-tests` |
| AC-007 | macos/Tests/UpdateInstallTests.swift › main | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/Support/LoopbackServer.swift $test_support macos/Tests/UpdateInstallTests.swift -framework Security -o .sdlc/.work/update-install-tests && .sdlc/.work/update-install-tests` |
| AC-008 | macos/Tests/UpdateInstallTests.swift › main | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/Support/LoopbackServer.swift $test_support macos/Tests/UpdateInstallTests.swift -framework Security -o .sdlc/.work/update-install-tests && .sdlc/.work/update-install-tests` |
| AC-009 | manual | Documents are checked by reading them; the end-to-end update needs a Developer ID-signed older build, the Mac's Accessibility grant and a real GitHub release |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — constitution §III v1.6.0, README (install and Privacy), prd.md §9, design-system.md (Updates section and menu), CHANGELOG Unreleased, knowledge/runbooks/release.md (both staples and the asset name are now load-bearing)
- [x] The change's record links the PRD section it implements — AC-002 cites prd.md §9
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — a Developer ID-signed 0.5.2 copy in a scratch folder, on a Mac that also has the Homebrew cask: Check for Updates → Update Now → it downloaded v0.5.3 from GitHub, reopened from the same path as the notarized release (`spctl`: Notarized Developer ID, stapled), the input method moved to 0.5.3, no `.rustkey-update` or temp folder left, and Vietnamese typing still worked (Accessibility kept; confirmed by the user)

## Must never break

- No download happens unless the user clicks "Update Now" or its menu item; the daily check only checks.
- The engine and the key path open no connection.
- The installed app path always holds one whole, signed app: a kill or failure at any moment never leaves it missing or half-copied.
- Nothing from the network becomes a URL or a file path as-is; temporary paths are made by Rustkey.
- A Homebrew install is never modified by Rustkey itself.
- Settings is still built only when opened (constitution §IV memory budget); nothing new runs while idle.

## Failure modes

- Untrusted input: the downloaded image and the app in it are attacker-controllable bytes until both signature checks pass, and the image is checked before `hdiutil` parses it → AC-004.
- A crash or kill mid-install: the swap is one atomic rename; the staging copy left behind is in a dot-named sibling folder that the next attempt removes → AC-005, must-never-break.
- I/O errors, a full disk, a failed mount or copy, a reply over 200 MB → AC-006.
- Concurrent use: a second click, the menu item during an update, or a check during an update → AC-003.
- Install locations Rustkey can't write (a standard user under an admin's `/Applications`, App Translocation, the read-only DMG) → AC-008.
- Rollback: if relaunch fails after the swap, the old process keeps running and the new app is in place for the next launch; nothing is lost.

## Out of scope

- A silent or scheduled background install.
- Delta updates, release notes in the app, and rollback to a previous version.
- Updating Homebrew installs in place (they keep `brew upgrade`).
- Asking for an administrator password to update a copy the user can't write.
- Changing the release process or adding a release asset.

## Review

**What fired and who chose:** Security (risk high), Code (risk high; `## Public Surface` adds Security.framework) and UI (`macos/Sources/**` is `areas.ui`). The user chose all three.

**Round 1** (`.sdlc/.work/findings/2026-12-10-m-one-click-update/*-r1.md`):
- Security (`sdlc:code-reviewer`, opus): FAIL.
  - SEC-1 (high): the "same version as offered" check lived only in the live closure the tests fake. Moved into `UpdateInstaller.installFrom`, with flow cases for an older and a newer version in the image.
  - SEC-2 (high): any team counted, so an Apple Development build got Update Now. The running copy's team now needs the Developer ID requirement (`UpdateInstall.developerID`).
  - SEC-7 (bug): an image left mounted by a killed update blocked later mounts. The next update detaches it.
  - Also fixed: SEC-3 (the signature check now runs with `.noNetworkAccess`, so it makes no lookups of its own, per §III) and SEC-5 (redirects only to `github.com` and `*.githubusercontent.com` over HTTPS, with a loopback test that a plain-HTTP redirect is never followed).
  - SEC-6 settled by the real-artifact run below. SEC-4 is a ticket.
- Code (built-in `code-review high`, rated by the orchestrator): FAIL.
  - CR-1 (medium, bug): stuck on "Installing…" if the relaunch failed. The same as UI-002.
  - CR-2 (medium, bug): an image left mounted. The same as SEC-7.
- UI (`sdlc:ui-reviewer`, opus): FAIL.
  - UI-001 (high): "Update Now" vanished on click, taking the focus with it. It now stays, disabled, while the update runs.
  - UI-002: a new `installed` state, "Rustkey X is installed. Restart Rustkey to finish.", with the existing Restart Now button.
  - Also fixed: UI-004 (the custom VoiceOver label is gone), UI-005 ("Đang tải về…"), UI-006 (design-system wording).
  - UI-003: the state file's UI mapping still says the menu item is disabled while updating. The code and design-system.md remove it, which is the behaviour kept.

**Round 2** (closing check): security PASS, code PASS, UI PASS. The lows in this change's own code were fixed, each with a test first, and `verify.py` closed them:
- SEC-R2-2 / CR2-2: a symlink at the mount point is never detached, and a stale image that won't detach stops the attempt before it downloads.
- CR2-1: the signature check measured 30–58 ms on disk and 11–18 ms in memory on the main thread at launch. The route and the team are now worked out lazily, only once a newer version is on offer.
- CR2-4: the duplicate version compare was dropped.
- UI-008: design-system.md now says "Check for Updates…" stays off until the restart.
- SEC-R2-3: the release runbook now says the offline check needs both staples.

**After review:** the hand test showed that any `Caskroom/rustkey` on the Mac hid Update Now from a DMG copy run elsewhere. The user chose to treat a copy as Homebrew only when it runs from the cask's path. AC-007 and its Decisions row were reworded, and the test covers both sides. This is a one-condition change in `UpdateInstall.route`, checked by the orchestrator and proven by the hand test; no third review round ran.

**Real artifacts:** `UpdateInstall.isValid` was run offline (`.noNetworkAccess`) against the stapled release `Rustkey.dmg` and the `Rustkey.app` inside it. With team 8YMJNX6QJT both are accepted; with another team both are refused. A freshly built, unnotarized app is refused, as it should be.

**Manual AC-009:** the docs were checked against the code by the security reviewer (round 1) and again after the AC-007 change. The end-to-end update was tried by hand; see the Definition of Done.

**Tickets:**
- SEC-4: re-check the app after the swap, and swap back if another admin process changed the staged copy in between.
- SEC-R2-1: no test pins which requirement the live installer passes to the image check and which to the app check. A swap would fail closed.
- UI-007: two Restart Now buttons can show at once if the language changed and an update installed without reopening.
- UI-009: on a failed relaunch, focus moves from Update Now to Restart Now.
- CR2-3: the menu gives no cue in the installed state.

**Drift:** recorded in the state file's Deviations: the test-change entries; `main.swift` making the route lazy; the runbook line; and the CI workflow left unchanged, since it doesn't run the Swift suite and `scripts/test-shell.sh` gained the installer tests.

**Lessons filed:** [knowledge/gotchas/foundation-private-var-paths.md](../../../knowledge/gotchas/foundation-private-var-paths.md); recurring defects: a safety check that lives only in a step the tests fake; a control that vanishes when clicked; an install-kind check made Mac-wide instead of for the running copy.
