# No flash in Chrome, Cốc Cốc and Edge: an optional Rustkey input source types there

## Why

**Request (verbatim):** "tao đang có một lỗi chỉ thấy được bằng video tao đã record lại" … "lâu lâu xuất hiện 1 lần bôi đen và thay thế chữ" … "trên orca cũng bị nháy nha, nhưng nhanh nên không thấy rõ thôi". After the one-letter fix: "Chưa đủ, muốn hết hẳn" and the chosen direction "Làm input method".

Typing Vietnamese in Chrome, Cốc Cốc, Edge and Electron apps (Orca, the Zalo desktop app) must look as smooth as in TextEdit: the word on screen changes from `nha` to `nhá` with no frame where it is selected, shortened or doubled. This serves everyone who chats or writes on the web, which is where most Vietnamese typing happens.

**Evidence and root cause.** A 60 fps recording (16.32.07) shows Chrome selecting the whole word for one frame before the replacement; after the parked fix (branch `2026-12-08-m-chrome-select-tail`, Shift+Left over the changed letters only) a second recording (17.36.04) shows one changed letter selected for one frame. In Orca (Electron, the Backspace path) the deleted letter vanishes for a frame. Every replacement Rustkey makes today is at least two synthetic key events (remove, then type); Chromium may paint between them. A single event can't carry both: a Unicode string holding `\b` or DEL before `á` loses the `á` in Chrome. The address bar adds a constraint: its inline autocomplete spends a Backspace on the suggestion (`goo` + Backspace + `ó` → `gooó`). Only the text input system's `insertText(_:replacementRange:)`, which an input method calls on the app, replaces a range in one step.

**The user's words:** "Làm input method" (over shipping the one-letter fix, an Accessibility write, or stopping). After B1: "Đổi ID của Rustkey" (one process, over a second input-method bundle) and "Trình duyệt trước" (browsers now, Electron apps later as their own change), after asking "why dont use this method for everything" and "can you fix orca first?". Then: "không đổi id mà thêm id cho ime đi" (a separate bundle ID for the input method; Rustkey.app keeps `dev.rustkey.app`), "lúc dùng chrome tao phải chuyển ime thủ công hay app tự chuyển?" (answered: neither; "Rustkey" stays the selected source), and "nếu làm ime thì đâu cần menu app để đổi vi/en hay mở settings nữa? tích hợp luôn vào menu của ime", folded into this change ("Gộp vào việc này"). Then: "bỏ chế độ tiếng anh đi, rustkey chỉ còn chế độ tiếng việt". After trying B2: "keep the v0.4.7 as-is, just add ime support for chrome and known apps that ime work better than the app" — the menu move and the Vietnamese-only change are withdrawn. After B3, on the tap path in Chrome under ABC: "include the fix for not replace all word" (part B4). After the install checks, on a same-version copy and a downgrade to 0.4.7: approved fixing both (part B5); a Settings button that opens Input Sources is a later change.

**B1's result (2026-12-08, 60 fps recordings read frame by frame, a throwaway `dev.rustkey.inputmethod.proof` bundle):** one `insertText(_:replacementRange:)` replaces cleanly in Zalo web (no selection, missing or doubled letter in any frame) and in Chrome's address bar with suggestions. In Orca's terminal (xterm.js) the range is ignored and the text appended (`nhaaps` → `nhaâps`); a DEL-prefixed insert fixes the terminal but corrupts ordinary fields, and Chrome and Electron report a document length of 0 everywhere, so the input method cannot tell a terminal from a text field. Electron apps therefore stay on the tap.

## Decisions

### Approaches considered

| Approach | Trade-off | Verdict |
|---|---|---|
| **A. Hybrid in one process** [chosen; scope cut to the three browsers after B1]: Rustkey.app is also an InputMethodKit input method. When Rustkey's input source is selected and the key goes to a Chromium or Electron app, the event tap lets the key through and the input method transforms it with the same engine and replaces in one `insertText(_:replacementRange:)`. Every other app keeps today's tap path. | Only the apps that flash change; Terminal, Adobe, Word, Spotlight keep their tested paths. Needs the user to pick "Rustkey" in the input menu once; the bundle moves to `~/Library/Input Methods`. | Chosen |
| B. Full input method: every app through IMK, the tap kept only for shortcuts | One path, but apps whose field ignores the replacement range corrupt text (B1: Orca's terminal), and the input method can't tell those fields apart; native AppKit apps barely flash today | Ruled out after B1 and the user's question "why dont use this method for everything" |
| C. Stay on synthetic events (ship the parked one-letter fix) or write through Accessibility (`AXSelectedText`) | No install change; but the letter flash stays, or (AX) needs Chrome's accessibility tree on for every tab and may break undo and web apps' own state | Ruled out by the user ("muốn hết hẳn"); C1 stays as the fallback below |

### The chosen approach in detail

| Decision | Ruled out | Why |
|---|---|---|
| **Part B1 is a proof, and a gate:** the smallest input method that sends Chromium and Electron keys through the engine and `insertText(_:replacementRange:)`, recorded at 60 fps in a Chrome page field, Chrome's address bar and Orca. The rest is built only if the recordings show no flash and the address bar is right. | Building the whole feature first | `insertText` with a replacement range is the only atomic path, but nothing here has run it in Chrome yet; if Chrome repaints anyway, the architecture change buys nothing. |
| Two processes: Rustkey.app keeps `dev.rustkey.app` (its settings, Accessibility grant, tap and Settings window); a small input-method bundle `dev.rustkey.inputmethod` (macOS registers input methods only with `inputmethod` in the ID) ships inside Rustkey.app and runs its own engine instance, linked from the same `librustkey_ffi` | Renaming Rustkey.app (one process); one process was the first design | The user's choice ("không đổi id mà thêm id cho ime đi"): no settings move and no new Accessibility grant. Constitution §I holds: one engine crate, two instances. |
| Shared settings: the input method reads Rustkey's defaults domain (`dev.rustkey.app`; neither is sandboxed) at start, and Rustkey posts a distributed notification on every settings change, after which the input method re-reads; learned words and abbreviations are read from the same Application Support files, and a word the input method learns is written there and announced the same way | An XPC service; duplicating settings | Settings change rarely and are small; a notification plus a re-read keeps one source of truth (Rustkey's domain) without a new service. |
| Install: Rustkey copies the input-method bundle (`dev.rustkey.inputmethod.Rustkey`: macOS skips an ID that ends in `.inputmethod`) from `Rustkey.app/Contents/Library/Input Methods/` into `~/Library/Input Methods/` on launch when it is missing or older, registers it and asks once to enable it (`TISRegisterInputSource`, `TISEnableInputSource`); macOS may list it only after the user adds it under Keyboard → Input Sources (or logs out), which the README explains; Rustkey never selects it | A pkg installer; a symlink | B1 proved a copied bundle registers; a copy keeps Rustkey.app in `/Applications` with its DMG, cask, launch-at-login and update flow unchanged. |
| **Rustkey 0.4.7 stays as it is** (menu bar item, VI/EN, the shortcut, per-app modes, every app typed by the tap under any input source). The "Rustkey" input source is optional: while it is selected, the listed apps type through it; with any other source (ABC) Rustkey types everywhere as today | Making the input source Rustkey's switch and menu (withdrawn) | The user: "keep the v0.4.7 as-is, just add ime support for chrome and known apps that ime work better". |
| The user selects the "Rustkey" input source once and keeps it; nothing switches sources per app | Selecting the source automatically when a browser activates | Per-app switching flickers the menu bar and races the first key; the routing inside Rustkey decides per key instead. |
| Routing: a key goes to the input method only when (1) Rustkey's own input source is the current one, (2) Vietnamese mode is on and Secure Input is off, and (3) the frontmost app is on the input-method list: Chrome, Cốc Cốc and Edge (`com.google.chrome`, `com.coccoc.coccoc`, `com.microsoft.edgemac`). Otherwise the tap works as today. An app joins the list only after a check by hand shows the input method types there correctly and better than the tap. Electron apps were cut after B1 (above). | Per-app automatic input-source switching | Switching sources per app shows in the menu bar and races the activation; one selected source plus routing inside Rustkey keeps a single switch the user sees. |
| The replacement: range = (caret − `backspaces` + `kept`, `backspaces` − `kept`), where the caret is `selectedRange().location` (the start of any selection, so the address bar's selected suggestion is left to Chrome), text = the tail after `kept`; one `insertText` call. No marked text, ever. A range that can't hold the word (caret < span, as in a hidden textarea of an editor or terminal) takes the fallback. | `setMarkedText` composition | Marked text is what draws the underline prd.md §2.2 set out to avoid; a direct insert with a range draws none. |
| Units: the engine counts Unicode scalars; `NSRange` counts UTF-16. B1 sends only replacements whose old and new text are all BMP and precomposed through the input method (Vietnamese words are); the full build adds the replaced span's UTF-16 length to the FFI result (a reported FFI change), so abbreviations and decomposed text go through too | Reading the document text to measure the span | AC-008: the shell reads no document text; only the engine knows what it rendered. |
| Fallback: when Rustkey's input source is not selected, Chrome, Cốc Cốc and Edge stay on the tap, which selects only the letters that change (Shift+Left once per letter, `backspaces − kept`) and types them, as on the parked branch `2026-12-08-m-chrome-select-tail` (part B4); Spotlight and `com.apple.campo` keep whole-word Option+Shift+Left. A field whose caret can't hold the change (`NSNotFound`, or before the changed letters, as in Google Docs) gets the key as typed in the input method and the word ends | Whole-word Option+Shift+Left in the browsers (0.4.7); Backspace (the address bar's autocomplete spends it); handing the field to the tap mid-word | The user: "include the fix for not replace all word": a flash, when Chrome paints between the two steps, then covers the changed letters, not the word. Docs ignores synthetic selections either way and was already broken in 0.4.7. |
| Install replaces a copy that is older, or the same version with different contents (a rebuilt or damaged bundle); a newer copy is kept | Version alone | Two builds with one version (development, a damaged copy) would otherwise never be repaired. |
| The input method types only while the running Rustkey is at least its own version (or no Rustkey runs); an older Rustkey (0.4.7 after a downgrade) gets every key passed through. It looks Rustkey up when an app launches or quits, never per key | Asking Rustkey over a notification; ignoring downgrades | 0.4.7's tap doesn't step aside, so both would type in Chrome; a version check needs nothing from 0.4.7. |
| EN mode, Secure Input, and keys the engine passes through: the input method returns `false` so the key reaches the app untouched | Consuming and reposting | Constitution §III; nothing is reposted. |
| prd.md §2.2 is amended by a decision record (`knowledge/decisions/`): CGEventTap stays the base; InputMethodKit is used for Chromium and Electron apps, with no marked text | Rewriting §2.2 | The tap stays the architecture; the record says where and why IMK joins it. |

**Settled by recommendation (check at approval):** [recommended] the Messenger desktop app (native, not Chromium) is out of scope; [recommended] other Chromium browsers (Brave, Arc, Vivaldi, Opera) join the list only after a check by hand.

**Proposals not asked for:** None.

## Acceptance criteria

Part B1 (the proof; a gate for the rest, passed 2026-12-08 for the browsers):
- **AC-001** Given Rustkey's input source is selected and a Chrome page field (Zalo web chat), when `nhấp nháy` is typed by hand repeatedly in Telex and in VNI and recorded at 60 fps, then no frame shows a selection, a missing letter or a doubled letter, and the text ends right (manual: real key press and a recording).
- **AC-002** Given Rustkey's input source is selected and Chrome's address bar with an inline suggestion, when `vieejt` is typed by hand, then the bar shows `việt` with nothing left over (manual).

The rest:
- **AC-004** Given a key, the routing sends it to the input method only when Rustkey's source is current, Vietnamese mode is on, Secure Input is off and the target is Chrome, Cốc Cốc or Edge; every other combination, Electron apps included, goes to the tap.
- **AC-005** Given an engine result (`backspaces`, `kept`, `text`) and the client's caret, the input method calls `insertText` once with range (caret − backspaces + kept, backspaces − kept) and the text after `kept`, and never sets marked text.
- **AC-006** Given Chrome, Cốc Cốc or Edge on the tap (Rustkey's source not selected), when a word is replaced with n letters to change, then the tap posts n Shift+Left presses (no Option, no Backspace) and then only the changed letters; with nothing to remove it posts only the text; Spotlight still selects the whole word with one Option+Shift+Left and retypes it. Given a field whose caret can't hold the changed letters (Google Docs keeps one letter), the input method lets the key through and ends the word, never typing over the wrong letters.
- **AC-007** Given EN mode, Secure Input, or a key the engine passes through, the input method returns `false` and inserts nothing.
- **AC-008** Given the input method's client, it never asks the client for document text (only the selected range).
- **AC-009** Given `make app`, Rustkey.app holds the input-method bundle (`dev.rustkey.inputmethod.Rustkey`, its connection name, controller class and Vietnamese repertoire in its Info.plist, Rustkey's version, signed); on launch Rustkey copies it into `~/Library/Input Methods` only when missing or older, never touches another bundle there, and registers it without selecting it.
- **AC-010** Given the routing decision on the key path, its measured cost stays under 1 ms per key (Constitution §IV).
- **AC-017** Given a bundle ID, the strategy is select-changed-tail for Chrome, Cốc Cốc and Edge, select-then-retype for Spotlight and `com.apple.campo`, and unchanged for every other app; select-changed-tail keeps the unchanged leading letters like the normal path (`viê` with 3 backspaces and 2 kept → 1, `ê`) and a decomposed letter stays whole.
- **AC-018** Given Chrome's address bar with an inline suggestion and ABC selected, when `vieejt` is typed by hand, then the bar shows `việt` with nothing left over (manual: synthetic input bypasses the tap).
- **AC-019** Given an installed input method of the same version as Rustkey's but with different contents, when Rustkey launches, then the bundled copy replaces it; identical contents are kept, a newer copy is kept.
- **AC-020** Given the running Rustkey versions and the input method's own, the input method is allowed to type when no Rustkey runs or every running Rustkey is at least its version (by number), and not when one is older.
- **AC-021** Given the input method is not allowed to type (an older Rustkey runs), when a key reaches it in a browser, then it inserts nothing, returns `false` and ends the word.
- **AC-011** Given a setting changed in Rustkey (Telex/VNI, tone style, a learned word, an abbreviation), when the next key reaches the input method, then it uses the new value.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | manual | needs a real key press in Chrome and a 60 fps recording, scanned frame by frame |
| AC-002 | manual | needs a real key press in Chrome's address bar |
| AC-004 | macos/Tests/InputRouteTests.swift › routes | `. ./scripts/swift-sources.sh && swiftc -O macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputRouteTests.swift -framework WebKit -o /tmp/rustkey-route-tests && /tmp/rustkey-route-tests` |
| AC-005 | macos/Tests/InputControllerTests.swift › replaces in one insert | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/InputMethod/InputKeyHandler.swift macos/Sources/Input/InputRoute.swift $app_state_sources $test_support macos/Tests/InputControllerTests.swift -L rust/target/release -lrustkey_ffi -framework Carbon -o /tmp/rustkey-input-controller-tests && /tmp/rustkey-input-controller-tests macos/InputMethod` |
| AC-006 | macos/Tests/TextInjectorTests.swift › Chromium selects the changed letters | `. ./scripts/swift-sources.sh && swiftc -O $injection_strategy_sources macos/Sources/Input/TextInjector.swift macos/Tests/TextInjectorTests.swift -o /tmp/rustkey-injector-tests && /tmp/rustkey-injector-tests` |
| AC-007 | macos/Tests/InputControllerTests.swift › passes through | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/InputMethod/InputKeyHandler.swift macos/Sources/Input/InputRoute.swift $app_state_sources $test_support macos/Tests/InputControllerTests.swift -L rust/target/release -lrustkey_ffi -framework Carbon -o /tmp/rustkey-input-controller-tests && /tmp/rustkey-input-controller-tests macos/InputMethod` |
| AC-008 | macos/Tests/InputControllerTests.swift › reads no text | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/InputMethod/InputKeyHandler.swift macos/Sources/Input/InputRoute.swift $app_state_sources $test_support macos/Tests/InputControllerTests.swift -L rust/target/release -lrustkey_ffi -framework Carbon -o /tmp/rustkey-input-controller-tests && /tmp/rustkey-input-controller-tests macos/InputMethod` |
| AC-009 | scripts/test-input-method-bundle.sh | `sh scripts/test-input-method-bundle.sh` |
| AC-011 | macos/Tests/SharedSettingsTests.swift › input method re-reads on notice | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/SharedSettings.swift $app_state_sources $test_support macos/Tests/SharedSettingsTests.swift -L rust/target/release -lrustkey_ffi -o /tmp/rustkey-shared-settings-tests && /tmp/rustkey-shared-settings-tests` |
| AC-017 | macos/Tests/InjectionStrategyTests.swift › mapping and edit | `. ./scripts/swift-sources.sh && swiftc -O $injection_strategy_sources macos/Tests/InjectionStrategyTests.swift -o /tmp/rustkey-strategy-tests && /tmp/rustkey-strategy-tests` |
| AC-018 | manual | needs a real key press in Chrome's address bar under ABC |
| AC-019 | macos/Tests/InputMethodInstallTests.swift › same version, different contents | `. ./scripts/swift-sources.sh && swiftc -O macos/Sources/System/InputMethodInstall.swift macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputMethodInstallTests.swift -framework Carbon -o /tmp/rustkey-im-install-tests && /tmp/rustkey-im-install-tests` |
| AC-020 | macos/Tests/InputRouteTests.swift › compatible Rustkey | `. ./scripts/swift-sources.sh && swiftc -O macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputRouteTests.swift -framework WebKit -o /tmp/rustkey-route-tests && /tmp/rustkey-route-tests` |
| AC-021 | macos/Tests/InputControllerTests.swift › an older Rustkey | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/InputMethod/InputKeyHandler.swift macos/Sources/Input/InputRoute.swift $app_state_sources $test_support macos/Tests/InputControllerTests.swift -L rust/target/release -lrustkey_ffi -framework Carbon -o /tmp/rustkey-input-controller-tests && /tmp/rustkey-input-controller-tests macos/InputMethod` |
| AC-010 | macos/Tests/InputRouteTests.swift › budget | `. ./scripts/swift-sources.sh && swiftc -O macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputRouteTests.swift -framework WebKit -o /tmp/rustkey-route-tests && /tmp/rustkey-route-tests` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (the Rustkey input source, Uninstall, a missing source), CHANGELOG, knowledge/decisions/input-method-for-chromium.md, two gotchas, docs/sdlc/design-system.md
- [x] The change's record links the PRD section it implements — prd.md §2.2 in ## Decisions, amended by knowledge/decisions/input-method-for-chromium.md
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the B1 gate recordings by hand (Zalo web, the address bar) and the install checks on the Intel Mac (2026-12-08); the shipped build's AC-001, AC-018 and the RK icon are checked by the user after the release, at their choice

## Must never break

- Apps outside Chrome, Cốc Cốc and Edge inject exactly as today (Terminal, Cursor, Adobe, Word, TextEdit, Spotlight).
- Whenever Rustkey's input source isn't the selected one, Rustkey works as 0.4.7 in every app; in the three browsers only the selection narrows to the changed letters. Its menu, VI/EN, shortcut and per-app modes never change.
- Chrome's address bar with an inline suggestion still ends with exactly the rendered word on the tap path.
- Other input methods (Pinyin, Japanese) still get their keys untouched and end the word (`CurrentInputMethod`).
- No keystroke or document text is logged, persisted or read; the input method reads only the caret's range (Constitution §III).
- Escape restore, Backspace recompute, abbreviations, and learned words behave the same in Chromium apps.
- A word begun through one path (tap or input method) is never continued by the other without a reset.
- Settings, learned words and abbreviations have one source of truth (Rustkey's defaults domain and its Application Support files); the input method never writes Rustkey's defaults.

## Failure modes

- The routing flips mid-word (focus moves from Zalo to the address bar, or the source changes) → the word ends (engine reset), like a click today → AC-004.
- A client with no usable caret (`NSNotFound`) → the fallback → AC-006.
- Chrome repaints even on `insertText` → B1's gate stops the feature before the rest is built → AC-001.
- Upgrade: an install in `/Applications` keeps its path and Accessibility grant; the first run installs the input method, and the README explains adding the "Rustkey" input source → AC-009.
- The input method and Rustkey disagree on a setting (a notification lost) → the input method re-reads on activation → AC-011. Rustkey not running: the input method still types in the listed apps with the last settings.
- An older input-method copy in `~/Library/Input Methods` after an update → replaced when older → AC-009; the same version with other contents → replaced → AC-019.
- A downgrade to 0.4.7 leaves the input method installed → it passes every key while the older Rustkey runs → AC-020, AC-021.
- Decomposed or non-BMP text, where scalars and UTF-16 differ → the synthetic path until the FFI reports UTF-16 lengths → AC-005.

## Out of scope

- Electron apps (Orca, Zalo desktop, VS Code, Cursor): cut after B1, a later change; they keep the tap. (The cut criterion was Orca's no-flash check.)
- Web terminals inside Chrome (xterm.js pages): a known limitation, the same failure as Orca's terminal.
- Google Docs and Sheets: already garbled with 0.4.7's synthetic keys (the user, 2026-12-08); the input method now types one-letter changes there and lets longer ones through. A later change (marked text, or another path) may fix it.
- Routing other apps through the input method (the Messenger desktop app is native).
- Moving Rustkey's menu into the input menu, and dropping the English mode: withdrawn by the user ("keep the v0.4.7 as-is").
- Marked-text composition (underlined pre-edit).
- Removing the flash on the tap path: any two-event replacement can paint in between; B4 only narrows it to the changed letters.

## Review

- **Recommended and chosen:** code review, because the track is L and the diff is large (21 source files, 1,148 added lines); UI review, because the diff touches `areas.ui` (`macos/Sources/**`). Chosen from the trigger list (L, self-chosen). Security didn't fire: risk is low, no `areas.sensitive` are set, and no untrusted input reaches a shell, file path or database.
- **Verdicts:**
  - Code review: `.sdlc/.work/findings/2026-12-08-l-chromium-input-method/code-reviewer-r1.md` → FAIL — H1, M1; `code-reviewer-r2.md` → PASS.
  - UI review: `ui-reviewer-r1.md` → FAIL — UI-H1; `ui-reviewer-r2.md` → PASS.
- **Fixed:**
  - **H1:** the input method never saw clicks, pastes or drags, so a word held across one replaced letters at the new caret. `InputKeyHandler` now ends a word whenever the caret isn't where the word's own keys left it. Test: `caretMovedFailures`. Round 2 found two bugs this fix added, both fixed with tests:
    - **R2-M1:** an unknown key reset the engine and lost the sentence capital. Unknown keys now only forget the caret. Test: `sentenceCapitalFailures`.
    - **R2-M2:** a click back to the previous key's caret position continued the word. The unmoved-caret allowance for Docs now lasts only while the caret hasn't moved since the word began. Test: `clickToLastCaretFailures`.
  - **M1:** a failed install left its staged bundle in `~/Library/Input Methods`. The staged copy is now removed on failure. Test: `failedCopyFailures`.
  - **M2:** the downgrade guard and the install compared `CFBundleVersion`, which a release may leave unchanged, so 0.4.8 beside 0.4.7 would type twice. Both now compare `CFBundleShortVersionString` (`InputRoute.versionKey`), which `make release` checks. Test: `releaseVersionFailures`, with the bundles' fixed build number.
  - **L1:** each key read the current input source twice. It now reads it once (`CurrentInputMethod.current()`). Test: `oneSourceReadPerKey`.
  - **F1–F4:** done: the dead test helper, the reflowed init, the self-capturing closure and the install comment.
  - **UI-H1:** the input source and its icon are now in `docs/sdlc/design-system.md`, as the user approved.
  - **UI-M1:** icon build errors are no longer hidden, and `test-input-method-bundle.sh` checks the icon key, the file and the template flag.
  - **UI-M2, UI-R2-L1:** README, CHANGELOG, the gotcha and the todo now give the "Keyboard → Text Input → Edit…" path.
  - **UI-M3, UI-L2, UI-L3, UI-R2-L3:** README wording fixed (a missing source, "the tap (see Injection strategies)", "an RK icon").
- **Tickets:**
  - **M3 (unconfirmed):** after an app switch, the input method may lag Rustkey's per-app mode for the first key. Fix: compute the mode from `AppModes` in the input method.
  - **L2 (unconfirmed):** a learned word may be lost when both processes save at once. Fix: re-read the file before saving.
  - **L3:** install and register failures are silent (covered in part by the todo for a Settings button).
  - **R2-M3 (unconfirmed):** Chrome may report a stale caret on very fast typing. Probe: type fast with key rollover in Zalo web.
  - A crash between the copy and the swap leaves a staged bundle; clean up `.RustkeyInputMethod.app.*` at launch.
  - **UI-L1:** the input source icon's 14 % corner radius against the badges' 30 %.
  - Test gaps: the caret after a replace-and-pass ending, and Backspace over the address bar's selected suggestion.
- **Drift and manual checks:**
  - **Deviations:** every line is in the state file's `## Deviations`.
    - B1's proof was a separate throwaway bundle.
    - Orca and Electron were cut after B1.
    - The bundle rename was withdrawn for a separate `dev.rustkey.inputmethod.Rustkey` bundle.
    - The menu move and the Vietnamese-only change were withdrawn ("keep the v0.4.7 as-is").
    - B4 changed the tap's selection to the changed letters; B5 added the same-version reinstall and the downgrade guard.
    - The Docs hand-over was withdrawn.
    - The icon is the RK mark.
    - The owner was handed over to the Mac mini, where the red runs were recorded again: by running the tests against Base's code, and with `red --at` for each changed locked test.
    - This review's own `test-change` and file lines.
  - **Manual checks:**
    - AC-001 (Zalo web, no flash) and AC-002 (address bar) passed at the B1 gate with the proof bundle.
    - Still to do on the shipped build, by the user after the release at their choice: AC-001 in Zalo with the Rustkey source, AC-018 (address bar under ABC, `vieejt` → `việt`), the RK icon after logout, and M4 (Spotlight over Chrome with the Rustkey source selected, `vieejt` → `việt`).
    - AC-001, AC-002 and AC-018 were also read against the code by the code review: consistent.
- **Lessons filed:**
  - [knowledge/gotchas/input-method-word-ends.md](../../../knowledge/gotchas/input-method-word-ends.md)
  - a recurring defect in `docs/sdlc/recurring-defects.md` (a second engine misses what ends a word for the first)
