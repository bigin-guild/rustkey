# Vietnamese in open and save panels

## Why

**Request (verbatim):** "lỗi trên finder, ô này không nhận thể bỏ dấu tiếng việt", then "Hình như nó xảy ra khi mở antigravity chọn folder thì finder ở đó không gõ dấu được". In the New Folder field of Antigravity's folder chooser, every key that adds a tone mark beeped and the field kept the letters as typed.

**Proof:** with the New Folder field focused, a word typed through a debug build of the tap logged, for each replacement, `front=com.google.antigravity target=com.google.antigravity lookup=app(antigravity)`. Text posted by pid reached the field only when posted to the panel's own process: `postToPid(Antigravity)` beeped, `postToPid(com.apple.appkit.xpc.openAndSavePanelService)` typed, and `TextInjector.replace` to that process typed `abc` → `abc1` → `abc` → `abê`.

**Root cause:** an open or save panel runs in `com.apple.appkit.xpc.openAndSavePanelService` and draws in the frontmost app's window. The system-wide Accessibility lookup names the frontmost app (from Rustkey's tap) or fails with `cannotComplete` (from a command-line tool); the window list names the frontmost app too. So `KeyFocus` sent the Backspaces and the toned word to the app, which has no field with the keys and beeps. Only the panel process's own focused element shows the field, and that element reports the frontmost app's pid.

A second fault on the way: on `cannotComplete` `KeyFocus` used the app that last answered, kept with no limit, so after an app switch a word could land in the app used before.

PRD: [§ 7 Swift Shell](../prd.md#7-swift-shell--thiết-kế-chi-tiết) (where the tap sends text).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Send the text to the panel process whose focused field belongs to the frontmost app | post to the session event tap for panels | the system routes it to the field, but a REPLACE_AND_PASS would then queue the text after the key it keeps |
| Same | post to the session event tap everywhere | same ordering problem, in every app |
| `OpenPanels` keeps which panel holds whose field from each panel process's `AXFocusedUIElementChanged` and `AXWindowCreated` notifications; a replacement reads that, and asks the panel once more only when it names the frontmost app | ask every panel process on each replacement | that cost 0.19 ms p50 (0.30 ms p99) on every replacement in every app; reading what the notifications said costs about 0.1 µs |
| The panel process is the one its observer was made for | the pid of the notification's element | a panel's elements report the pid of the app it draws in, so every panel was taken for its app and every word beeped (seen in a log of the first build) |
| A panel that answers `cannotComplete` keeps what its notifications said, when notified and when asked again | drop it on `cannotComplete` | an open panel failed 5 of 719 lookups in a minute of typing, 4 in a row, about 50 ms each; each would have sent a word to the app and beeped |
| Ask the panels whatever the system-wide lookup says, except when it names another app | ask only on `cannotComplete` | from the tap the lookup names the frontmost app while Antigravity's panel has the keys |
| On `cannotComplete`, a panel the notifications know wins over the last answer | the last answer first | TextEdit's panel fails the system-wide lookup; after Spotlight was used over TextEdit, the last answer was Spotlight's, and the word went there |
| A `cannotComplete` lookup uses the last answer only while the frontmost app is the one it was recorded under | drop the fallback | Spotlight, busy searching, still needs it |
| The lookup returns `app`, `none` or `busy`, and `KeyFocus` keeps the last answer | a static cache inside the Accessibility call | the fallback and panel rules become testable without Accessibility |

Known gap: Spotlight opened over an app whose panel is open, and busy at the moment of a replacement, sends the word to the panel. Spotlight answering in time, as it does almost always, is unaffected.

## Acceptance criteria

- **AC-001** While an open or save panel of the frontmost app has the keys, the text goes to the panel's process, whether the lookup names the frontmost app or fails.
- **AC-002** When the lookup names another app (Spotlight), that app gets the text and no panel is asked.
- **AC-003** After a lookup answered in one app, a failed lookup while another app is frontmost sends the text to the frontmost app.
- **AC-004** A failed lookup while the same app is frontmost still sends the text to the app that last answered (Spotlight), unless a panel of that app has the keys.
- **AC-005** A replacement in an app with no panel open asks no panel process.
- **AC-006** A panel that closed without its notification being seen gets no text; a panel that fails a lookup while open keeps it.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/KeyProcessorTests.swift › aPanelBehindTheFrontmostAnswerGetsTheText, anOpenPanelOfTheFrontmostAppGetsTheText | `./scripts/test-shell.sh` |
| AC-002 | macos/Tests/KeyProcessorTests.swift › anotherAppWithTheKeysAsksNoPanel | `./scripts/test-shell.sh` |
| AC-003 | macos/Tests/KeyProcessorTests.swift › aBusyLookupAfterAnAppSwitchTypesInTheFrontmostApp | `./scripts/test-shell.sh` |
| AC-004 | macos/Tests/KeyProcessorTests.swift › aBusySpotlightKeepsTheKeys, aPanelAfterSpotlightGetsTheText | `./scripts/test-shell.sh` |
| AC-005 | macos/Tests/KeyProcessorTests.swift › withNoPanelOfTheFrontmostAppNoPanelIsAsked, aKnownPanelOfTheFrontmostAppIsCheckedOnce | `./scripts/test-shell.sh` |
| AC-006 | macos/Tests/KeyProcessorTests.swift › aPanelClosedUnnoticedGetsNoText, aBusyPanelNotificationKeepsWhatWasKnown, aPanelBusyWhileTypingKeepsTheText | `./scripts/test-shell.sh` |

The observer wiring (which process a notification came from) talks to Accessibility and has no unit test; the hand check below covers it.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased); the README doesn't describe where text is sent; no privacy claim changes (the panel check reads which process has the focused element, never its text)
- [x] The change's record links the PRD section it implements — prd.md § 7, linked in Why
- [x] A user-visible change tried by hand — 2026-12-10, a debug build logged the target of each replacement (no keys or text) while `vieejt` was typed: Antigravity's New Folder field → its panel process, Spotlight → `com.apple.campo`, TextEdit's Open panel search field → its panel process, Orca → Orca with no panel asked

## Performance

- `KeyFocus.target` with the lookup answered and no panel of the frontmost app: about 0.1 µs (2,000 runs); asking every panel process, as the first version did, was 0.19 ms p50, 0.30 ms p99.
- Footprint idle: 14,975,816 B (14.28 MiB) against 14,746,440 B for 0.5.3; peak since launch 15,614,792 B (14.89 MiB). Under the 15 MB budget, with about 0.1 MiB left at the peak.

## Must never break

- Spotlight gets the text while the app behind it stays frontmost (`aPanelWithTheKeysGetsTheText`, `aBusySpotlightKeepsTheKeys`, `anotherAppWithTheKeysAsksNoPanel`).
- With no panel and no other focused app, the frontmost app gets the text (`withoutAnotherFocusedAppTheFrontmostGetsIt`).
- Another app's panel left open behind does not take the text: its element belongs to that app, not the frontmost one.

## Out of scope

- Escape after a word in a panel restores the typed keys and is swallowed, so the panel stays open, as in every app.

## Review

No review ran: no trigger fired.
