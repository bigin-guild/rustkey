# An opt-in daily update check

## Why

**Request (verbatim):** "immplement likely worth building list and worth considering list". This is item 9 of docs/sdlc/todo.md: "Opt-in daily update check, off by default (amend constitution § III)."

Rustkey checks for updates only when the user clicks "Check for Updates…", so most users never learn a new version is out. UniKey and OpenKey check on their own (competitor gap list, user-approved 2026-12-05). The user chose an opt-in daily check that is off by default, with a constitution amendment (2026-12-05). The user approved the amendment text on 2026-12-06, together with a line about settings backups that came out of the backup change's review. This is Settings, [prd.md § 7.4](../prd.md), and privacy, [prd.md § 9](../prd.md).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Constitution v1.5.0, § III. The one allowed request MAY also be sent automatically, at most once every 24 hours, only while the user has turned on Settings → About → "Check for updates daily", which is off by default. A new bullet: a backup the user saves from Settings MAY hold a copy of the learned words, in the file the user chooses | On by default | The user's choice (2026-12-05) and approval of the text (2026-12-06) |
| Settings → About → Updates gets a `Toggle` "Check for updates daily" ("Tự động kiểm tra cập nhật mỗi ngày"), off by default, last in the Updates section, below the result. It is stored as `rustkey.dailyUpdateCheck` | A menu item; a choice of interval | Next to the manual check it extends. Daily is what the user asked for |
| While it is on, Rustkey checks at launch and then every hour whether 24 hours have passed since the last check, and only then sends the same request, with the same headers and the same ephemeral session. Turning it on checks at once if one is due. A day is 24 hours by the Mac's clock; a clock set back before the last check restarts the day from now, so it never waits out the gap. Every check, manual or automatic, successful or not, is recorded as `rustkey.lastUpdateCheck`, so there is at most one automatic request a day, and a failure isn't retried until the next day | A retry after a failure; checking only at launch | A menu-bar app can run for weeks without relaunching. Never retrying sooner keeps "once a day" true |
| A newer version adds an item to the menu, "Download Rustkey 1.2.3" (the same text as About's link, in both languages), which opens its release page ("Tải về Rustkey 1.2.3"). The version is stored as `rustkey.latestKnownVersion`, so the offer survives a relaunch, and a failed automatic check keeps it; a check that finds nothing newer, or an installed version that caught up, ends it. About shows the result as it does today. VoiceOver reads only the result of a click; an automatic check is silent | A notification; an alert | A notification needs permission, and an alert would interrupt typing. The menu is where Rustkey speaks |
| One `UpdateChecker` is made at launch and shared by the menu and Settings. `UpdateChecker` takes its preferences and clock (`now`), and keeps neither in tests that pass none | | The menu and About show the same result. The schedule can be tested without waiting a day |

## Acceptance criteria

- **AC-001** Given a fresh install, then "Check for updates daily" is off, and no request is made at launch or after any time passes.
- **AC-002** Given it is on, when it is turned on or Rustkey launches, then one request is made if no check happened in the last 24 hours, and none otherwise. Over any day, at most one automatic request is made, whatever the result. The request is the same as the manual check's.
- **AC-003** Given it is on and stored, when Rustkey launches again, then it is still on. Turning it off stops all automatic requests.
- **AC-004** Given a check finds a newer version, then the menu offers "Download Rustkey <version>", which opens that release's page. Otherwise the menu has no such item.
- **AC-005** Given Settings → About, then the toggle reads in English and Vietnamese, and the pane fits.
- **AC-006** Given the constitution, then § III allows exactly this automatic request and the backup copy, at version 1.5.0, and the README's privacy section says so.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/DailyUpdateCheckTests.swift › offByDefault | `mkdir -p rust/target && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/UpdateCheck.swift $test_support macos/Tests/DailyUpdateCheckTests.swift -o rust/target/daily-update-tests && rust/target/daily-update-tests` |
| AC-002 | macos/Tests/DailyUpdateCheckTests.swift › checksOncePerDay | `mkdir -p rust/target && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/UpdateCheck.swift $test_support macos/Tests/DailyUpdateCheckTests.swift -o rust/target/daily-update-tests && rust/target/daily-update-tests` |
| AC-003 | macos/Tests/DailyUpdateCheckTests.swift › settingPersistsAndStops | `mkdir -p rust/target && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/UpdateCheck.swift $test_support macos/Tests/DailyUpdateCheckTests.swift -o rust/target/daily-update-tests && rust/target/daily-update-tests` |
| AC-004 | macos/Tests/DailyUpdateCheckTests.swift › menuOffersTheDownload | `mkdir -p rust/target && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/UpdateCheck.swift $test_support macos/Tests/DailyUpdateCheckTests.swift -o rust/target/daily-update-tests && rust/target/daily-update-tests` |
| AC-005 | macos/Tests/LocalizationTests.swift › vietnameseCopy, englishCopy (the toggle); fit by SettingsWindowTests | `scripts/test-shell.sh` |
| AC-006 | manual | docs/sdlc/constitution.md § III and README § Privacy read against this record |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (Privacy, the About line, the backup leaving the daily check out), constitution v1.5.0 § III, CHANGELOG, design-system.md (About's Updates section, the menu item), todo (item 9 done)
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4 and § 9
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — evidence: the About pane rendered in English and Vietnamese with a newer version found and the toggle on, fitting; the schedule, the stored setting, the menu offer and the request driven through UpdateChecker with a moved clock (DailyUpdateCheckTests). The menu item itself wasn't clicked, so the user tries it before merge

## Must never break

- The manual check is unchanged, and so is its request.
- With the setting off, Rustkey opens no connection on its own.
- Nothing about the user or the Mac goes in the request, and the engine and the key path never touch the network.

## Out of scope

- Downloading or installing an update.
- Choosing the interval.
- Release notes in the app.

## Review

**What fired:** Code (`macos/Sources/App`, the test script) and UI (a Settings toggle and a menu item). Security didn't fire as its own review: the request is the existing one, unchanged and tested equal, and the code review checked the § III limits.

**Round 1.** `sdlc:code-reviewer` FAIL; `sdlc:ui-reviewer` raised the toggle's place, the Vietnamese copy and the VoiceOver point.
- Code M1, fixed: a clock set back after a check stopped the daily check until real time caught up. A check in the future now restarts the day from now, with no request.
- Code M2 and UI, fixed: VoiceOver read the result of automatic checks. Only a check the user clicks is announced.
- UI, fixed: the toggle moved below the result and the Download link. The Vietnamese copy is "Tự động kiểm tra cập nhật mỗi ngày" and "Tải về Rustkey %@".
- Code L1, fixed: the menu's offer is stored (`rustkey.latestKnownVersion`), so it survives a relaunch and a failed automatic check. L2, fixed: the README says a backup leaves out the daily check. L3, fixed: `live()` takes its preferences, and the update tests pass none. L4, fixed: 24 hours by the Mac's clock, in the record and README. F1, fixed: the `live` comment.

**Round 2.** `sdlc:code-reviewer` PASS, every round-1 fix confirmed.
- L5, accepted with the docs narrowed: a failed check the user clicks hides the menu's offer until the next launch, since About then says the check failed. README and design-system.md say so.

**Drift:** in Deviations: the round-1 test changes (DailyUpdateCheckTests, LocalizationTests, UpdateCheckTests), each red again at Base.

**Lessons filed:** none new.
