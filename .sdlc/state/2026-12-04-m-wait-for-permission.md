# 2026-12-04-m-wait-for-permission
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-wait-for-permission.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 9 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: c4a1cfc
Owner: tam.mai@bigin.vn
Tool: claude-code
Verified: c4a1cfc tree 58b15a7827be35170552cd1bfc7c5a6714529e3f
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- TapWatchdog.tick already installs a missing tap once trusted and never touches one without trust: macos/Sources/Input/TapWatchdog.swift:56
- The menu is rebuilt on every open (MenuBar.menuNeedsUpdate), so a live AXIsProcessTrusted() check there hides the notice once permission is on

## Tasks
1. **Tap start waits for the permission** — AC-001
   - Files: `macos/Sources/Input/TapWatchdog.swift`, `macos/Sources/Input/EventTapManager.swift`, `macos/Tests/TapWatchdogTests.swift`
2. **Launch without the alert, notice in the menu** — AC-002 AC-003
   - Files: `macos/Sources/App/MenuContent.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Sources/App/main.swift`, `macos/Tests/MenuTests.swift`
3. **Docs** — AC-003
   - Files: `README.md`, `docs/sdlc/design-system.md`

## Public Surface
- none

## UI mapping
- Menu (`NSMenu`, MenuBar.menuNeedsUpdate), only while `AXIsProcessTrusted()` is false, at the top: a disabled item with `PermissionNotice.accessibilityMissing.title`, a disabled hint item with its message (the Secure Input lock item plus hint pattern, without an icon), "Open Accessibility Settings…" (an enabled item opening `settingsURL`), then a separator. No new icon, color or component.
- Launch alert (`NSAlert`, warning): only for the tap refused while trusted (`PermissionNotice.tapFailed`), unchanged.

## Test lock
- `macos/Tests/MenuTests.swift` sha256:9daff5ee6e59b34b1c7f4b961756da55e92427f59755db226e334dc3c43db783
- `macos/Tests/TapWatchdogTests.swift` sha256:d88274a40c580da2fad959a80f3ed483f12973260bd592c552eb8bbd6a85a4bf

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M; first-launch behaviour chosen by the user (Wait in menu bar)
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran UI (diff touches areas.ui macos/Sources/**), not asked: low risk
- 2026-12-04 Stage 3: fail — UI review r1 PASS; fixing medium UIR menu-width (bug in code this change touched)
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 test-change macos/Tests/MenuTests.swift What: permissionNoticeFailures also checks the menu's hint lines (two, each at most 60 characters, naming the pane and that typing starts). Why: UI review r1 medium: the 100-character alert sentence reused as one menu item widens the whole menu.

## Open questions
-
