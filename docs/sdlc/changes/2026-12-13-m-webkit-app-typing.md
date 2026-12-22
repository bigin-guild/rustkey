# Vietnamese marks in WebKit apps (Tauri): no lost marks, no flicker

## Why

**Request (verbatim):** "lỗi gõ dấu trên app sdlc loop (tauri)" (typing marks is broken in the SDLC Loop app, a Tauri app). Asked for the symptom: "chữ nháy nhưng có lúc có dấu có lúc không" (letters flicker, and sometimes the mark sticks, sometimes not), in both the Tiptap editor and the plain fields. On the fix: "default input method, fallback tap chờ sau backspace nếu input method không tồn tại hoặc khác rustkey" (the input method by default; when the Rustkey input source isn't there or another source is selected, the tap waits after the backspaces). On recognising these apps: detect Tauri/WebKit apps on their own, not a fixed list.

Amends knowledge/decisions/input-method-for-chromium.md: WebKit apps join the input method's apps, found by what their executable links instead of by a hand-checked bundle ID.

**Proof.** A minimal WKWebView app (an `NSWindow` holding a `WKWebView` with a `<textarea>`, logging `keydown`, `beforeinput` and `input`), typed into with real key events posted at the HID tap while Rustkey 0.5.8 ran on the tap:

- `vieejt ` gave `viêt `; `tieesng vieejt nam ` gave `tieng viet nam ` in 3 of 4 runs.
- The log for `tieesng`: `keydown:ê … input:insertText:ê|tiê`, then `keydown:ế … |tiêế`, then `keydown:Backspace … |tiê`. Rustkey posted Backspace, then `ế`; WebKit handled `ế` first, and the late Backspace deleted it.
- The same events posted by a test program to its own WKWebView: 0 of 5 words right with no wait after the Backspace; with 5 ms, 19 of 20 in a contenteditable field (Tiptap's kind); 10 and 15 ms, 20 of 20.
- The same app under a bundle ID on the input method's list (`com.microsoft.edgemac`, with the Rustkey input source selected): `tiếng việt nam ` in 3 of 3 runs in a `<textarea>` and 2 of 2 in a contenteditable field. WebKit received `insertReplacementText`, one event per replacement, so nothing to flicker.

**Root cause.** WKWebView forwards each key to its web content process and doesn't keep a Backspace ahead of the text event that follows it at once, so the text lands first and the Backspace deletes it. Between the two events the page also paints the shortened word: the flicker. The Rustkey input source replaces the letters with one `insertText(_:replacementRange:)`, which WebKit honours.

**How a WebKit app is recognised.** SDLC Loop (`dev.tammai.agentfactory`) has no Tauri marker in its Info.plist; its executable loads `/System/Library/Frameworks/WebKit.framework/Versions/A/WebKit`. Electron apps bundle Chromium and don't load the system WebKit.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A WebKit app is a frontmost app whose executable has a load command for `/System/Library/Frameworks/WebKit.framework/`, read from the Mach-O load commands (thin or universal), once per bundle ID and cached | A fixed bundle-ID list; reading the focused element through Accessibility per key | Tauri apps have any bundle ID (the user chose auto-detection); the input method has no Accessibility grant, and both sides must decide alike |
| Apple's own apps (`com.apple.*`) never count, Safari included | Routing Safari too | Safari's address bar has its own inline-suggestion behaviour that no one has checked; Mail and Notes type in AppKit text views the tap already handles |
| With the Rustkey input source selected, Vietnamese on and Secure Input off, a WebKit app goes to the input method, like the Chromium browsers | Tap only | One insert per replacement: no lost mark, no flicker (proof above) |
| With any other input source (or the input method missing), the tap posts the backspaces, waits 15 ms, then the text | 5 ms (19 of 20); a wait after every event | 10 and 15 ms passed every run; one wait per replacement keeps the added latency at 15 ms, within the ~50 ms budget (gotchas/replacement-latency.md). The flicker stays on this path |
| A third-party app that loads WebKit only for a help page but types in AppKit fields still goes to the input method | Excluding it | `insertText(_:replacementRange:)` works in AppKit text views too, and the input method already handles them in a browser's panels |

## Acceptance criteria

- **AC-001** — With the Rustkey input source selected, Vietnamese on and Secure Input off, a non-Apple app whose executable loads WebKit is routed to the input method, on both sides: the tap steps aside and the input method types the word with one insert per replacement (`tieesng` → one insert of `ế` over `ê`).
- **AC-002** — An executable is recognised as loading WebKit from its Mach-O load commands, thin or universal; one that doesn't (an Electron-style app, a plain tool), a missing file or an unreadable one is not. An app is looked up once per bundle ID.
- **AC-003** — `com.apple.*` apps (Safari, TextEdit, Mail) are never WebKit apps, whatever they load, and keep their current route and injection.
- **AC-004** — On the tap (another input source selected), a replacement in a WebKit app posts its backspaces, waits at least 15 ms, then posts the text; the wait happens once per replacement, never between letters, and not at all for a replacement with no backspaces.
- **AC-005** — Other apps keep their injection: Chrome's selection path, Terminal's per-letter pacing and the plain path get no new wait.
- **AC-006** — By hand, in SDLC Loop's Tiptap editor and a plain field, with a real keyboard: `tieesng vieejt nam` types `tiếng việt nam` with the Rustkey input source (no flicker), and with ABC selected (marks right).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/InputRouteTests.swift › webKitRouteFailures; macos/Tests/InputControllerTests.swift › webKitAppFailures | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputRouteTests.swift -framework WebKit -o .sdlc/.work/route-tests && .sdlc/.work/route-tests && sh scripts/test-input-controller.sh` |
| AC-002 | macos/Tests/InputRouteTests.swift › machOFailures | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputRouteTests.swift -framework WebKit -o .sdlc/.work/route-tests && .sdlc/.work/route-tests` |
| AC-003 | macos/Tests/InputRouteTests.swift › webKitRouteFailures | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputRouteTests.swift -framework WebKit -o .sdlc/.work/route-tests && .sdlc/.work/route-tests` |
| AC-004 | macos/Tests/TextInjectorTests.swift › webKitPauseFailures | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O $injection_strategy_sources macos/Sources/Input/TextInjector.swift macos/Tests/TextInjectorTests.swift -o .sdlc/.work/injector-tests && .sdlc/.work/injector-tests` |
| AC-005 | macos/Tests/InjectionStrategyTests.swift › webKitStrategyFailures | `mkdir -p .sdlc/.work && . ./scripts/swift-sources.sh && swiftc -O $injection_strategy_sources macos/Tests/InjectionStrategyTests.swift -o .sdlc/.work/strategy-tests && .sdlc/.work/strategy-tests` |
| AC-006 | manual | Synthetic keys skip the tap (gotchas/testing-the-event-tap.md); the installed build is typed into with a physical keyboard |

## Must never break

- Chrome, Cốc Cốc and Edge still go to the input method; Electron apps (VS Code, Zalo) stay on the tap.
- English mode and Secure Input keep every app on the tap.
- The key path never reads an executable more than once per app.
- The input method still reads only the caret, never the field's text.

## Out of scope

- Safari and other Apple apps.
- The flicker on the tap path (another input source selected): only the lost marks are fixed there.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md (input source section, injection strategies), CHANGELOG.md (Unreleased), knowledge/decisions/input-method-for-chromium.md (amended), docs/sdlc/design-system.md (Settings footer); the input method still reads only the caret
- [x] The change's record links the PRD section it implements — amends knowledge/decisions/input-method-for-chromium.md, itself an amendment of prd.md §2.2 (CGEventTap over IMK); linked in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — AC-006: the user ran the new build and typed `tieesng vieejt nam` with a physical keyboard in SDLC Loop's Tiptap editor and a plain field, with the Rustkey input source and with ABC: all passed (2026-12-13)

## Review

**What fired:** UI (the diff touches `areas.ui`, `macos/Sources/**`). Security (low risk, no sensitive area) and Code (Public Surface none, 5 source files, under 300 added lines) didn't fire. Ran without asking: low risk.

**UI review round 1 (`sdlc:ui-reviewer`): PASS**, three mediums fixed:
- UI-3 (bug): `isWebKitApp` cached "no" for an app not found yet, so the tap and the input method, each with its own cache, could route an app differently and nothing would type Vietnamese there. Fixed test first: nothing is cached without an executable.
- UI-1: the Settings input-source footer named only the browsers; it now names Tauri apps (English, vi, design-system.md). Its key moved onto the `NSLocalizedString(` line, which also fixes `scripts/test-localization.sh`, failing on main because the split line hid the key.
- UI-2, UI-4, UI-5: CHANGELOG and README wording (the flicker stays on the tap; the WebKit row is picked by the executable, not the bundle ID).
- UI-6 withdrawn: the input method's client reports the frontmost app, as the tap does.

**UI review round 2 (closing check): PASS.** Every round-1 finding gone. UI-7 (vi wording "app" → "ứng dụng") and UI-8 (low bug: an unreadable executable cached "no"; fixed test first, only a file that opened is cached) fixed; UI-10 README wrapping fixed.

**Tickets:** UI-9, an app never found among running apps is looked up again on each key (cheap; kept so the two processes agree).

**Drift:** test changes to InputControllerTests (key map gained `g`) and InputRouteTests (UI-3, UI-8 cases), each re-red at Base; the Settings footer files joined the Docs task (UI-1). All in the state file's Deviations.

**Manual:** AC-006 passed by the user's hand test.

**Lessons filed:** [knowledge/gotchas/webkit-backspace-order.md](../../../knowledge/gotchas/webkit-backspace-order.md); [knowledge/decisions/input-method-for-chromium.md](../../../knowledge/decisions/input-method-for-chromium.md) amended.
