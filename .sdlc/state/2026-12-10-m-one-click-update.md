# 2026-12-10-m-one-click-update
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-10-m-one-click-update.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 16 files)
Risk: high   (untrusted downloaded disk image reaches hdiutil, file paths and the installed app; code-signing trust decision)
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-10
Base: b066409
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: b066409 tree 55056c063426c8a9901caa107d00381a64c5f4f4
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- Current offer: UpdateStatus.available(version) and its download URL, macos/Sources/App/UpdateCheck.swift:35; menu item built at macos/Sources/App/MenuBar.swift:122
- Relaunch.restart(pid:bundlePath:run:quit:) already waits for the pid and reopens the bundle: macos/Sources/App/SettingsView.swift (enum Relaunch)
- Settings tests compile SettingsView.swift in several test-shell.sh binaries: each needs UpdateInstall.swift and -framework Security added
- Privacy tests must check the wire on a loopback server (recurring defect); UpdateCheckTests already does this for the check request
- Relaunch reinstalls the input method: main.swift installInputMethod() copies a newer RustkeyInputMethod.app

## Tasks
1. **Installer: download, verify, mount, stage, swap, eligibility (Homebrew, writable, team)** — AC-002 AC-004 AC-005 AC-006 AC-007 AC-008
   - Files: `macos/Sources/App/UpdateInstall.swift`, `macos/Tests/UpdateInstallTests.swift`
2. **Status, Settings rows and menu item** — AC-001 AC-003 AC-006
   - Files: `macos/Sources/App/UpdateCheck.swift`, `macos/Sources/App/SettingsView.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Sources/App/main.swift`, `macos/Tests/UpdateCheckTests.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Resources/en.lproj/Localizable.strings`
3. **Build and test scripts** — AC-001 AC-002
   - Files: `scripts/build.sh`, `scripts/test-shell.sh`, `.github/workflows/sdlc-verify.yml`
4. **Constitution, README, PRD, design system, changelog** — AC-009
   - Files: `docs/sdlc/constitution.md`, `README.md`, `docs/sdlc/prd.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`

## Public Surface
- dependency `Security.framework (system)` — AC-004

## UI mapping
- Settings → General → "Updates" section (design-system.md "Updates"): after the result text, a system `Button` "Update Now" (same style as "Check for Updates…", no custom tint) before the existing `Link` "Download"; both disabled/hidden rules per AC-001, AC-003, AC-007, AC-008. Progress and failure copy reuse the `.secondary` result `Text`. The Homebrew footer shows only for a Homebrew install or a copy that can't update itself. Row changes refit the window (recurring defect: a pane changing height).
- Menu: the existing update `NSMenuItem` slot (MenuBar.swift:122) reads "Update to Rustkey <version>" when the copy can update, else "Download Rustkey <version>" as today; disabled while updating.
- Copy (vi): "Cập nhật ngay", "Cập nhật lên Rustkey %@", "Đang tải Rustkey %@…", "Đang cài Rustkey %@…", "Không cài được bản cập nhật. Hãy tải về để cài."

## Test lock
- `macos/Tests/UpdateCheckTests.swift` sha256:d8127750ad2180e51f5e041b0875bc22c730080917d13670d88e1dd24690cb19
- `macos/Tests/UpdateInstallTests.swift` sha256:6a19735ba04520672b981d1986a619c56caf180259757b4f6757964e5df10828

## Gate log
- 2026-12-10 Stage 1: pass — plan approved by the user (Approve plan)
- 2026-12-10 Stage 2: pass
- 2026-12-10 review: ran security, code, ui (risk high; public surface; areas.ui), chosen by the user
- 2026-12-10 Stage 3: fail — review r1: security FAIL (SEC-1, SEC-2, SEC-7; fixing SEC-3, SEC-5 too), ui FAIL (UI-001, UI-002; fixing UI-004..006 too)
- 2026-12-10 Stage 2: pass
- 2026-12-10 Stage 3: pass — review r2: security, code, ui PASS; fixing round 2 lows in this change: SEC-R2-2/CR2-2 (stale mount via symlink, failed detach), CR2-1 (launch-time signature check cost), CR2-4, UI-008
- 2026-12-10 Stage 2: pass
- 2026-12-10 Stage 3: pass — hand test: a Caskroom anywhere hid Update Now for a DMG copy elsewhere; user chose to check the running copy's path (AC-007 refined)
- 2026-12-10 Stage 2: pass
- 2026-12-10 Stage 3: pass

## Deviations
- 2026-12-10 test-change macos/Tests/UpdateInstallTests.swift What: the fixture app's marker file moved from Contents/ to Contents/Resources/. Why: codesign refuses an unsealed file in Contents/, so the ad-hoc fixture couldn't be signed; no assertion changed.
- 2026-12-10 test-change macos/Tests/UpdateInstallTests.swift What: added review round 1 cases: a wrong version in the image (SEC-1), Developer ID team (SEC-2), no-network flag (SEC-3), redirect policy and a redirect to plain HTTP (SEC-5), a stale mount detached by the next update (SEC-7); FileServer takes extra headers. Why: review round 1 findings; no assertion weakened.
- 2026-12-10 test-change macos/Tests/UpdateCheckTests.swift What: Update Now stays shown, disabled, while the update runs (UI-001); an installed-but-not-relaunched state with Restart Now (UI-002). Why: review round 1 findings; no assertion weakened.
- 2026-12-10 test-change macos/Tests/UpdateInstallTests.swift What: round 2 cases: a symlink at the mount point is never detached, a stale image that won't detach stops the attempt before downloading (SEC-R2-2, CR2-2). Why: review round 2 lows fixed in this change; no assertion weakened.
- 2026-12-10 macos/Sources/App/main.swift What: the route and the running team are worked out lazily (UpdateChecker.route is an autoclosure, UpdateInstall.signedTeam a static let) instead of at launch. Why: CR2-1, the signature check measured 30-58 ms on disk and 11-18 ms in memory on the main thread after the tap starts (constitution §IV). Effect: nothing signature-related runs until a newer version is on offer and the menu or Settings shows it.
- 2026-12-10 knowledge/runbooks/release.md What: one line saying the updater needs both staples and the asset name Rustkey.dmg. Why: SEC-R2-3, the signature check runs offline, so an unstapled release breaks every in-app update. Effect: docs only.
- 2026-12-10 test-change macos/Tests/UpdateInstallTests.swift What: the Homebrew route needs the running copy at the cask's path; a DMG copy elsewhere on a Mac with a Caskroom updates itself. AC-007 and its Decisions row reworded. Why: the hand test found a Mac-wide Caskroom check hid Update Now from a copy run elsewhere; the user chose to check the running copy.

## Open questions
-
