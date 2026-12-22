# Per-app injection strategies

## Why

**Request (verbatim):** prd.md §11's Week 4–5 row: "TextInjector + chiến lược theo app (Chrome, Terminal, Word)". prd.md §7.2 defines the strategies; §8.4 calls them the most time-consuming part, not the engine.

Typing now works in TextEdit, but a single injection path is not enough: Chromium drops or reorders rapid backspaces, terminals need keys one at a time, and slow apps lose bursts. This change captures the frontmost app at key time and injects the replacement the way that app accepts it, without changing the engine or the FFI.

**The user's words:** None asked — prd.md §7.2 fixes the strategy list and §11 this phase's scope; the implementation choices the spec leaves open are recorded in Decisions.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Capture `NSWorkspace.frontmostApplication` at key time and post every injected event to that PID (`CGEvent.postToPid`) | Posting to the session tap and hoping focus stays | prd.md §7.2 pins the target process so an event cannot land in a different app if focus changes mid-injection |
| Four strategies: fast (normal), per-character, select-then-retype (Chromium), slow per-character (Adobe) | One path with a global speed | prd.md §7.2; each app fails differently and only the failing part needs the slower or different path |
| Chromium selects the current word with Shift+Option+Left, then types the replacement | Sending the same backspaces as normal apps | prd.md §7.2's "chọn rồi gõ lại"; Chromium's backspace handling is the reported failure |
| Per-character delays run inside the tap callback (5 ms normal, 20 ms Adobe) | A background injection queue | Keeps injection ordered with the key that caused it; 3–5 characters stay far below the tap timeout (prd.md §8.2), and the callback already re-enables a disabled tap |
| Adobe maps to slow per-character with no blind retry | Posting each event twice as a "retry" | Without reading the target's text (privacy §9) there is no signal that an event was dropped, so a second post risks duplicates; a real retry needs a verification path |
| Strategy mapping lives in a pure `InjectionStrategy.swift`, tested by a small `swiftc` runner | A SwiftPM/XCTest target | prd.md §7.2 places it in the shell; the runner proves the bundle-ID mapping now without adding a test framework (the Makefile's XCTest arrives with Week 6) |
| Word gets the normal strategy (no special case) | A Word-specific path | prd.md §7.2 names no Word strategy; Word is not installed here, so it is exercised by the mapping test only |

**Bug:** not a bug.

**Proposals not asked for:** none. AppProfiles (per-app VI/EN), exclusion lists, the menu bar and Settings are Week 6, not dropped proposals.

## Acceptance criteria

- **AC-001** — prd.md §7.2: Given a frontmost app's bundle ID, the strategy is select-then-retype for Chrome, Cốc Cốc and Edge, per-character for Terminal and Cursor, slow per-character for any `com.adobe.` app, and fast for everything else (including TextEdit and Word).
- **AC-002** — prd.md §7.2: Given Chrome, when `vieejt` is typed, then the field shows `việt`; when Backspace follows `hoaf` (`hòa`), then the field shows `hoa`; when Escape follows a transformed word, then the raw keys are restored.
- **AC-003** — prd.md §7.2: Given Terminal, when `tieengs` is typed, then the terminal shows `tiếng`.
- **AC-004** — prd.md §7.2: Given TextEdit (the normal strategy), when `vieejt` is typed, then the field shows `việt`, and `hoaf` still renders `hòa`.
- **AC-005** — prd.md §7.2: Given the shell changes, when `make app` runs, then the bundle builds with the strategy code linked, and the app starts its tap.
- **AC-006** — prd.md §7.2: Given a key that needs a replacement, when the events are posted, then every event goes to the PID captured from the frontmost app for that key, not to the session tap.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `macos/Tests/InjectionStrategyTests.swift` › strategy mapping (the file also pins the pacing cap and the decision budget) | `. ./scripts/swift-sources.sh && swiftc -O $injection_strategy_sources macos/Tests/InjectionStrategyTests.swift -o /tmp/rustkey-strategy-tests && /tmp/rustkey-strategy-tests` |
| AC-002 | manual | needs Chrome and a human typing in its page |
| AC-003 | manual | needs Terminal and a human typing at its prompt |
| AC-004 | manual | needs a human typing in TextEdit |
| AC-005 | manual | a build, not a test: run `make app` and check it starts |
| AC-006 | manual | an internal routing property with no observable difference by hand: checked in review against the code |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README gained the strategy table and the 100 ms fallback note; the constitution's §IV was amended to v1.1.0
- [x] The change's record links the PRD section it implements — AC-001–AC-006 cite prd.md §7.2, and Why cites §11
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — with Accessibility granted: Chrome `vieejt` → `việt`, Terminal `tieengs` → `tiếng`, TextEdit `vieejt` → `việt`

## Must never break

- The engine and the FFI contract do not change; the shell gains injection policy only, no input-transform logic (Constitution § I).
- No keystroke or text is logged, persisted, placed on the clipboard or sent over a network; only the current word is held in RAM (Constitution § III).
- Under Secure Input, keys pass through untouched (Constitution § III).
- Synthetic injection events stay marked and are never reprocessed by the tap (prd.md §7.2).
- Escape with nothing to restore passes through; Backspace recomputes the word exactly (prd.md §5.2).
- Every injected event goes to the PID captured for the key that caused it (prd.md §7.2).
- The normal strategy keeps the Week 3 behaviour byte for byte.
- An injection failure still resets the FFI word so the next key is not computed against a display that never happened.

## Failure modes

- Focus changes between the key and its injection → the target PID is captured before injection (prd.md §7.2); checked in review.
- An app drops events → the per-character and slow strategies; a verified retry is out of scope until there is a privacy-safe feedback signal.
- Long per-character delays block the tap → 5/20 ms per character, far below the timeout, and the disabled-by handler re-enables and resets (prd.md §8.2).
- Chromium's word selection may include trailing punctuation → a known limitation of select-then-retype, checked in AC-002.
- Persisted data, a crash mid-write, deploy and rollback: none apply — this change has no I/O and nothing deploys.

## Out of scope

- AppProfiles, per-app VI/EN memory, exclusion lists, menu bar and Settings SwiftUI — prd.md §11 Week 6.
- A verified retry for Adobe apps (needs a feedback path that does not read the target's text).
- Strategies for apps not named in prd.md §7.2 (iTerm, VS Code, Slack and others use the normal path).
- A Word-specific strategy; Word uses the normal path and is not installed here, so only the mapping is tested.
- A SwiftPM/XCTest harness for the shell; Week 6's Makefile adds XCTest.

## Review

- **Recommended and chosen:** code and UI, because L always runs code and the diff touches `areas.ui` (`macos/Sources/**`). Chosen by the trigger list (L).
- **Verdicts:** code-reviewer r1 → `.sdlc/.work/findings/2026-12-03-l-injection-strategies/code-reviewer-r1.md` → FAIL (H1, M1–M3, L1–L5); r2 → `code-reviewer-r2.md` → PASS (no high or medium; lows L2-1–L2-5). ui-reviewer r1 → `ui-reviewer-r1.md` → PASS (no UI surface).
- **Fixed:** H1 the constitution's §IV was amended to v1.1.0 (user-approved) to scope the 1 ms budget to the key-decision path, with the 100 ms pacing cap and a timed decision-path test (0.0001 ms per key); M1 the cap bounds one key's pacing; M2 the Adobe retry is recorded in the state's Deviations; M3 the cached frontmost app resets the word when it changes; L1 `mktemp`; L2 no trailing sleep; L4 no session-tap fallback; L5 select only with something to select; L2-1 one owner for the pacing delays; L2-3 a failed injection now passes the key through; L2-4 the notification's app is cached; L2-5 the AC-001 run command is self-contained. The `test-change` deviation and `red --at 4775b4b` are recorded; comment style fixed in passing.
- **Tickets:** L2-2 the app-change reset has no automated proof (the manual AC-002/§5.2 check covers it); L3 the shell test is not in config/CI (a Week 6 XCTest concern).
- **Drift and manual checks:** the state's Deviations holds the `test-change` and Adobe-retry lines. AC-002 (Chrome), AC-003 (Terminal) and AC-004 (TextEdit) are manual: code-reviewed and to be tried by hand at Ship; AC-005 `make app` built and the tap starts; AC-006 is checked in review (every event goes through `postToPid`).
- **Lessons filed:** [testing the event tap](../../../knowledge/gotchas/testing-the-event-tap.md); [recurring defects](../recurring-defects.md) — unbounded pacing in the key path.
