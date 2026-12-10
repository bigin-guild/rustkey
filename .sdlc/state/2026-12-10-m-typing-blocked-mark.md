# 2026-12-10-m-typing-blocked-mark
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-10-m-typing-blocked-mark.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 16 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-10
Base: aeee9b2
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: aeee9b2 tree 0a4e716a132dd37557d7a15af8e9bbcc034d35ef
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Menu notice built in MenuBar.menuNeedsUpdate (macos/Sources/App/MenuBar.swift:101); status item content from StatusMark.contents (macos/Sources/App/StatusMark.swift)
- macOS records the responsible app's PID in kCGSSessionSecureInputPID (a terminal child shows as the terminal app), and drops the key when nobody holds Secure Input
- Swift tests are standalone swiftc binaries; scripts/test-shell.sh runs them all

## Tasks
1. **Secure Input holder lookup** — AC-004 AC-005 AC-006
   - Files: `macos/Sources/System/SecureInputOwner.swift`, `macos/Tests/SecureInputOwnerTests.swift`
2. **Notice names the holder** — AC-001 AC-002 AC-003
   - Files: `macos/Sources/App/MenuContent.swift`, `macos/Tests/MenuTests.swift`
3. **Blocked mark, monitor and spoken label** — AC-007 AC-008 AC-009
   - Files: `macos/Sources/App/StatusMark.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Assets/rustkey-badge-blocked.svg`, `macos/Tests/MenuIconTests.swift`, `scripts/build.sh`, `scripts/test-menu-icon.sh`, `scripts/test-shell.sh`
4. **Vietnamese copy** — AC-010
   - Files: `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/LocalizationTests.swift`
5. **Docs** — AC-011
   - Files: `README.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`, `docs/sdlc/changes/2026-12-10-m-typing-blocked-mark.md`

## Public Surface
- none

## Test lock
- `macos/Tests/LocalizationTests.swift` sha256:7e576e0c1d61aeefa9bc2e3823ef55ecda2fe4594b9b1ea13a46d2263e375d07
- `macos/Tests/MenuIconTests.swift` sha256:98c9b641e17c97c1259693c90f66eb12ddfbe222d9a8650abef31165f8010d43
- `macos/Tests/MenuTests.swift` sha256:c0c6756a46b6a6ec4b0342ad2e9241c4e8da21591ccc05fadce58f889f46d589
- `macos/Tests/SecureInputOwnerTests.swift` sha256:b73b146bd707c2ee15c499ab74bb2d58b15051caae9dbc45857d733686099b13

## Gate log
- 2026-12-10 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-10 Stage 2: pass
- 2026-12-10 review: ran code, UI (diff 8 source files / 362 lines; touches areas.ui macos/Sources/**), not asked: low risk
- 2026-12-10 Stage 3: fail — UI review r1 mediums M1-M4 fixed in Build
- 2026-12-10 Stage 2: pass
- 2026-12-10 Stage 3: pass
- 2026-12-10 Stage 4: fail — AC-011 by hand: the menu showed no Secure Input notice; Terminal releases Secure Input when Rustkey's menu takes focus
- 2026-12-10 Stage 2: pass
- 2026-12-10 review r2: code-reviewer PASS (lows L1-L3 ticketed); hand check AC-011 passed after the AC-012 fix
- 2026-12-10 Stage 3: pass

## Deviations
- 2026-12-10 test-change macos/Tests/LocalizationTests.swift What: the Vietnamese copy for the lock/unlock hint and the named-app hint. Why: UI review r1 M1 (macOS writes khóa) and M2 (name Nhập liệu bảo mật instead of nó). Effect: same assertions, corrected strings.
- 2026-12-10 test-change macos/Tests/MenuIconTests.swift What: adds menuSnapshotFailures (AC-012) and passes holder: { nil } to the two existing TypingBlockMonitor constructions. Why: the hand check (AC-011) found the menu empty, since Terminal lets go of Secure Input when Rustkey's menu takes focus; the monitor now keeps the holder it last saw. Effect: AC-007 to AC-009 assertions unchanged.

## Open questions
-
