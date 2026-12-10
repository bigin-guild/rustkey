# Escape in Spotlight and open and save panels closes them, and teaches nothing

## Why

**Request (verbatim):** "tại sao gõ việt rồi esc thì bị chuyển thành vieets, xảy ra trên spotlight, điều này làm cho từ vieets lưu vào danh sách ghi nhớ". Escape right after a converted word gives back the typed keys and, the second time, learns them ([2026-12-06-m-escape-learns-twice](2026-12-06-m-escape-learns-twice.md), which made one Escape that closes Spotlight teach nothing). In Spotlight, Escape is how it closes: the word turned back into its keys, and closing Spotlight twice after one word taught that word, so it stopped converting everywhere. The New Folder field of an open panel showed the same: Escape turned `việt` back into `vieejt` and the panel stayed open.

PRD: [§ 7 Swift Shell](../prd.md#7-swift-shell--thiết-kế-chi-tiết).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Where the keys go is Spotlight (`com.apple.campo`, `com.apple.Spotlight`) or an open or save panel, Escape passes through and ends the word, as with "Escape gives back the typed keys" off | keep the restore there | Escape closes these; the restore swallowed it and taught the word |
| Decided by where the keys go (`KeyFocus.target`), asked only for Escape | the frontmost app | Spotlight takes the keys while another app stays frontmost |
| The word ends with `vietkey_reset` | the engine's Escape-off path | what has the keys closes, so the pending sentence capital has nothing left to apply to |

## Acceptance criteria

- **AC-001** After a converted word, Escape with Spotlight's keys passes through and hands nothing to learn; the next key starts a new word.
- **AC-002** Escape closes Spotlight and open and save panels, and nothing else: TextEdit and Chrome keep the restore.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/KeyProcessorTests.swift › escapeInSpotlightClosesItAndTeachesNothing | `./scripts/test-shell.sh` |
| AC-002 | macos/Tests/KeyProcessorTests.swift › escapeClosesSpotlightAndPanels | `./scripts/test-shell.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased); no privacy claim changes
- [x] The change's record links the PRD section it implements — prd.md § 7, linked in Why
- [x] A user-visible change tried by hand — 2026-12-10: Spotlight, `vieejt` then Escape, twice: Spotlight closes and `vieejt` still types `việt` in TextEdit; in TextEdit Escape still gives back `vieejt`

## Must never break

- Escape in an ordinary field still gives back the typed keys and learns them the second time.
- With "Escape gives back the typed keys" off, Escape passes everywhere (`escapeOffPassesTheKeyAndEndsTheWord`).

## Out of scope

- Other launchers where Escape closes (Raycast, Alfred): they join the list after a check by hand.
- A word already learned this way stays learned; it can be removed in Settings → Text → learned words.

## Review

No review ran: no trigger fired.
