# Vietnamese marks in WebKit apps that run without a bundle ID

## Why

**Request (verbatim):** "dùng computer use kiểm tra app sdlc loop đang mở có ô nhập liệu nhừng không nhập tiếng việt được, chữ được chữ mất" (use computer use to check the open SDLC Loop app: it has an input field, but Vietnamese doesn't type in it, some letters come out and some get lost). On the fix: "ừ, sửa trong Rustkey đi" (yes, fix it in Rustkey).

Follows 2026-12-13-m-webkit-app-typing, which recognises WebKit apps by bundle ID only.

**Proof.** The open SDLC Loop window belongs to `/Users/tammai/github/af/target/debug/agent-factory`, a Tauri dev binary run outside any `.app`. macOS reports no bundle ID for it (Orca's app list gives `bundleId: null`). `otool -L` shows that it loads `/System/Library/Frameworks/WebKit.framework/Versions/A/WebKit`. Synthetic keys don't go through the tap (gotchas/testing-the-event-tap.md), so the failing unit tests below are the proof.

**Root cause.** `InputRoute.isWebKitApp` returns false when there is no bundle ID, and `InjectionStrategy.forBundleID` returns `.normal` for a missing ID before it looks at `webKit`. So the tap posts Backspace and the text with no wait, and WebKit handles the text first. This is the lost-mark bug from gotchas/webkit-backspace-order.md.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| With no bundle ID, read the executable of the target's process (`NSRunningApplication(processIdentifier:).executableURL`), check its load commands as before, and cache the answer by executable path | Caching by pid; a fixed path list | A path names the binary, while a pid can be reused for another one. An answer that can't be read yet isn't cached, as with bundle IDs |
| An app with no bundle ID stays on the tap and gets the 15 ms pause, even with the Rustkey input source selected | Sending it to the input method | The input method knows its client only by bundle ID. If the tap stepped aside and the input method didn't recognise the app, no key would be transformed at all |
| An empty bundle ID counts as none | — | `NSRunningApplication` can report either one |

## Acceptance criteria

- **AC-001** — A process with no bundle ID (nil or empty) whose executable loads the system WebKit counts as a WebKit app. One that loads no WebKit (an Electron-style binary), a process with no executable and a missing pid (0 or less) do not. Each executable path is read once, and a process not found yet is asked again at the next key.
- **AC-002** — An app with a bundle ID is still found by its bundle ID: the executable of its process is never read, and `com.apple.*` apps never count.
- **AC-003** — In a WebKit app with no bundle ID, a replacement on the tap pauses before the text (`.pauseBeforeText`). An app with no bundle ID that isn't WebKit keeps the plain path.
- **AC-004** — With the Rustkey input source selected, an app with no bundle ID stays on the tap.
- **AC-005** — By hand, with a real keyboard, in SDLC Loop run from `target/debug`: `tieesng vieejt nam` types `tiếng việt nam`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/InputRouteTests.swift › unbundledWebKitFailures | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputRouteTests.swift -framework WebKit -o .sdlc/.work/route-tests && .sdlc/.work/route-tests` |
| AC-002 | macos/Tests/InputRouteTests.swift › unbundledWebKitFailures | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputRouteTests.swift -framework WebKit -o .sdlc/.work/route-tests && .sdlc/.work/route-tests` |
| AC-003 | macos/Tests/InjectionStrategyTests.swift › unbundledStrategyFailures | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O $injection_strategy_sources macos/Tests/InjectionStrategyTests.swift -o .sdlc/.work/strategy-tests && .sdlc/.work/strategy-tests` |
| AC-004 | macos/Tests/InputRouteTests.swift › unbundledWebKitFailures | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputRouteTests.swift -framework WebKit -o .sdlc/.work/route-tests && .sdlc/.work/route-tests` |
| AC-005 | manual | Synthetic keys skip the tap (gotchas/testing-the-event-tap.md), so the installed build is checked with a physical keyboard |

## Must never break

- Bundled Tauri apps, Chrome, Cốc Cốc and Edge keep their route and injection; Electron apps stay on the tap.
- The key path never reads an executable more than once per path.
- English mode and Secure Input keep every app on the tap.

## Out of scope

- Routing apps with no bundle ID to the input method (see Decisions).
- The flicker on the tap path.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md (input source section: apps with no bundle stay on the tap with the wait), CHANGELOG.md (Unreleased), knowledge/gotchas/webkit-backspace-order.md; the privacy claims are unchanged
- [x] The change's record links the PRD section it implements — follows 2026-12-13-m-webkit-app-typing (linked in Why), which amends knowledge/decisions/input-method-for-chromium.md, itself an amendment of prd.md §2.2
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: the agent has no physical keyboard, and synthetic keys skip the tap (gotchas/testing-the-event-tap.md). The owner chose to type AC-005 in SDLC Loop run from target/debug, with the PR build, before merging

## Review

**Fired:** UI only (the diff touches `areas.ui`, `macos/Sources/**`). Security and code didn't fire: low risk, Public Surface `- none`, 3 source files. Not asked: low risk.

**Verdicts:** UI reviewer r1, PASS with no findings. Every source change is routing and injection logic, with no view, string or asset.

**Tests:** AC-001 to AC-004 failed first, then passed (verify.py). `scripts/test-shell.sh` passed through `KeyProcessorTests`.

**Drift:** README.md joined the docs task (one deviation).

**Manual:** AC-005 has not been checked yet. The owner types `tieesng vieejt nam` with a physical keyboard in SDLC Loop run from target/debug.

**Lessons filed:** [knowledge/gotchas/webkit-backspace-order.md](../../../knowledge/gotchas/webkit-backspace-order.md) (apps with no bundle ID).
