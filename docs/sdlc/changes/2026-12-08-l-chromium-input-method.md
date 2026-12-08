# Rustkey becomes an input source: no flash in Chrome, Cốc Cốc and Edge, and its menu moves into the input menu

## Why

**Request (verbatim):** "tao đang có một lỗi chỉ thấy được bằng video tao đã record lại" … "lâu lâu xuất hiện 1 lần bôi đen và thay thế chữ" … "trên orca cũng bị nháy nha, nhưng nhanh nên không thấy rõ thôi". After the one-letter fix: "Chưa đủ, muốn hết hẳn" and the chosen direction "Làm input method".

Typing Vietnamese in Chrome, Cốc Cốc, Edge and Electron apps (Orca, the Zalo desktop app) must look as smooth as in TextEdit: the word on screen changes from `nha` to `nhá` with no frame where it is selected, shortened or doubled. This serves everyone who chats or writes on the web, which is where most Vietnamese typing happens.

**Evidence and root cause.** A 60 fps recording (16.32.07) shows Chrome selecting the whole word for one frame before the replacement; after the parked fix (branch `2026-12-08-m-chrome-select-tail`, Shift+Left over the changed letters only) a second recording (17.36.04) shows one changed letter selected for one frame. In Orca (Electron, the Backspace path) the deleted letter vanishes for a frame. Every replacement Rustkey makes today is at least two synthetic key events (remove, then type); Chromium may paint between them. A single event can't carry both: a Unicode string holding `\b` or DEL before `á` loses the `á` in Chrome. The address bar adds a constraint: its inline autocomplete spends a Backspace on the suggestion (`goo` + Backspace + `ó` → `gooó`). Only the text input system's `insertText(_:replacementRange:)`, which an input method calls on the app, replaces a range in one step.

**The user's words:** "Làm input method" (over shipping the one-letter fix, an Accessibility write, or stopping). After B1: "Đổi ID của Rustkey" (one process, over a second input-method bundle) and "Trình duyệt trước" (browsers now, Electron apps later as their own change), after asking "why dont use this method for everything" and "can you fix orca first?". Then: "không đổi id mà thêm id cho ime đi" (a separate bundle ID for the input method; Rustkey.app keeps `dev.rustkey.app`), "lúc dùng chrome tao phải chuyển ime thủ công hay app tự chuyển?" (answered: neither; "Rustkey" stays the selected source), and "nếu làm ime thì đâu cần menu app để đổi vi/en hay mở settings nữa? tích hợp luôn vào menu của ime", folded into this change ("Gộp vào việc này"). Then: "bỏ chế độ tiếng anh đi, rustkey chỉ còn chế độ tiếng việt".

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
| Install: Rustkey copies the input-method bundle from `Rustkey.app/Contents/Library/Input Methods/` into `~/Library/Input Methods/` on launch when it is missing or older, then registers and enables it (`TISRegisterInputSource`, `TISEnableInputSource`); it never selects it for the user | A pkg installer; a symlink | B1 proved a copied bundle registers; a copy keeps Rustkey.app in `/Applications` with its DMG, cask, launch-at-login and update flow unchanged. |
| The user selects the "Rustkey" input source once and keeps it; nothing switches sources per app | Selecting the source automatically when a browser activates | Per-app switching flickers the menu bar and races the first key; the routing inside Rustkey decides per key instead. |
| **The menu moves into the input menu:** while Rustkey's input source is enabled, Rustkey shows no menu bar item; the input method's menu (the input menu, under "Rustkey") holds what Rustkey's menu holds today: the Accessibility notice, the Secure Input and other-input-method notices, an available update, Settings…, Quit Rustkey (no VI/EN items: below). Each item sends its command to Rustkey (distributed notification); Settings stays Rustkey's window | Keeping both menus | The user's request; one icon in the menu bar. |
| **No English mode:** once the input source is enabled, Rustkey is always Vietnamese; typing English means selecting another source (ABC) with macOS's own switch (Globe, Control+Space, the input menu). Rustkey's VI/EN state, its switch shortcut (and the Globe option), the per-app remembered modes (`rustkey.appModes`) and their Settings rows go | Two modes of the input source | The user's request ("rustkey chỉ còn chế độ tiếng việt"); macOS already switches sources and, with "Automatically switch to a document's input source", remembers one per window. |
| [recommended] The apps Rustkey starts in English today (`englishBundleIDs`, `englishBundlePrefixes`: Adobe, JetBrains, ToDesktop) become apps where Rustkey passes every key, with the Rustkey source selected or not | Dropping the list | Those apps break with Rustkey's replacements; the list protected them, and without an English mode passing is the same protection. |
| [recommended] Until the input source is enabled, Rustkey keeps today's VI/EN, shortcut and per-app modes unchanged (one code path, gated on "enabled") | Removing them for everyone at once | An updated user who hasn't added the source would otherwise lose the only way to type English without quitting Rustkey. |
| [recommended] Until the "Rustkey" input source is enabled (an update from today's version), Rustkey works as today and keeps its menu bar item, which offers "Add the Rustkey input source…" (opens Keyboard settings); once enabled, the item goes | Requiring the source right after the update | Otherwise an update silently stops Vietnamese typing for everyone until they find the setting. |
| With the source enabled, Rustkey changes keys only while "Rustkey" is the selected source: choosing ABC (or any other source) turns Rustkey off | The tap working under any source, as today | The input source is the on/off switch once it is Rustkey's UI; it also keeps Pinyin and other input methods untouched as today. |
| The input method starts Rustkey.app when it is selected and Rustkey isn't running | A separate login item for the input method | The tap, settings and Settings window live in Rustkey; selecting the source must be enough to type. |
| Routing: a key goes to the input method only when (1) Rustkey's own input source is the current one, (2) Vietnamese mode is on and Secure Input is off, and (3) the key's target app is Chrome, Cốc Cốc or Edge (bundle IDs `com.google.chrome`, `com.coccoc.coccoc`, `com.microsoft.edgemac`). Otherwise the tap works as today. Electron apps were cut after B1 (above). | Per-app automatic input-source switching | Switching sources per app shows in the menu bar and races the activation; one selected source plus routing inside Rustkey keeps a single switch the user sees. |
| The replacement: range = (caret − `backspaces` + `kept`, `backspaces` − `kept`), where the caret is `selectedRange().location` (the start of any selection, so the address bar's selected suggestion is left to Chrome), text = the tail after `kept`; one `insertText` call. No marked text, ever. A range that can't hold the word (caret < span, as in a hidden textarea of an editor or terminal) takes the fallback. | `setMarkedText` composition | Marked text is what draws the underline prd.md §2.2 set out to avoid; a direct insert with a range draws none. |
| Units: the engine counts Unicode scalars; `NSRange` counts UTF-16. B1 sends only replacements whose old and new text are all BMP and precomposed through the input method (Vietnamese words are); the full build adds the replaced span's UTF-16 length to the FFI result (a reported FFI change), so abbreviations and decomposed text go through too | Reading the document text to measure the span | AC-008: the shell reads no document text; only the engine knows what it rendered. |
| Fallback: when Rustkey's input source is not selected, or the client reports no usable selected range (`NSNotFound`, or too short), Chromium uses the parked one-letter path (Shift+Left over the changed letters, merged from `2026-12-08-m-chrome-select-tail`) | Whole-word selection | Never worse than today. |
| EN mode, Secure Input, and keys the engine passes through: the input method returns `false` so the key reaches the app untouched | Consuming and reposting | Constitution §III; nothing is reposted. |
| prd.md §2.2 is amended by a decision record (`knowledge/decisions/`): CGEventTap stays the base; InputMethodKit is used for Chromium and Electron apps, with no marked text | Rewriting §2.2 | The tap stays the architecture; the record says where and why IMK joins it. |

**Settled by recommendation (check at approval):** [recommended] the fallback to the one-letter path rather than whole-word; [recommended] if B1's gate fails, the parked one-letter fix (`2026-12-08-m-chrome-select-tail`) ships on its own; [recommended] the Messenger desktop app (native, not Chromium) is out of scope.

**Proposals not asked for:** None.

## Acceptance criteria

Part B1 (the proof; a gate for the rest, passed 2026-12-08 for the browsers):
- **AC-001** Given Rustkey's input source is selected and a Chrome page field (Zalo web chat), when `nhấp nháy` is typed by hand repeatedly in Telex and in VNI and recorded at 60 fps, then no frame shows a selection, a missing letter or a doubled letter, and the text ends right (manual: real key press and a recording).
- **AC-002** Given Rustkey's input source is selected and Chrome's address bar with an inline suggestion, when `vieejt` is typed by hand, then the bar shows `việt` with nothing left over (manual).

The rest:
- **AC-004** Given a key, the routing sends it to the input method only when Rustkey's source is current, Vietnamese mode is on, Secure Input is off and the target is Chrome, Cốc Cốc or Edge; every other combination, Electron apps included, goes to the tap.
- **AC-005** Given an engine result (`backspaces`, `kept`, `text`) and the client's caret, the input method calls `insertText` once with range (caret − backspaces + kept, backspaces − kept) and the text after `kept`, and never sets marked text.
- **AC-006** Given a Chromium app while Rustkey's source is not selected, or a client with no selected range or one shorter than the word, a replacement uses Shift+Left over the changed letters, then the tail.
- **AC-007** Given EN mode, Secure Input, or a key the engine passes through, the input method returns `false` and inserts nothing.
- **AC-008** Given the input method's client, it never asks the client for document text (only the selected range).
- **AC-009** Given `make app`, Rustkey.app holds the input-method bundle (`dev.rustkey.inputmethod`, its connection name, controller class, Vietnamese repertoire and the two modes in its Info.plist); on launch Rustkey copies it into `~/Library/Input Methods` only when missing or older, never touches another bundle there, and registers and enables it without selecting it.
- **AC-010** Given the routing decision on the key path, its measured cost stays under 1 ms per key (Constitution §IV).
- **AC-011** Given a setting changed in Rustkey (Telex/VNI, tone style, a learned word, an abbreviation), when the next key reaches the input method, then it uses the new value.
- **AC-012** Given Rustkey's input source is enabled, Rustkey shows no menu bar item, and the input menu's Rustkey menu holds the items today's menu holds, each doing the same thing.
- **AC-013** Given the input source is enabled, Rustkey has no English mode: no VI/EN items in the menu, no switch shortcut, no per-app mode, and the Settings rows for them are hidden; in an app of today's English list Rustkey passes every key.
- **AC-014** Given Rustkey's input source is enabled but another source (ABC) is selected, Rustkey changes no key.
- **AC-015** Given Rustkey's input source is not enabled yet, Rustkey types as today and its menu bar item offers to add the input source.
- **AC-016** Given Rustkey isn't running, when its input source is selected, the input method starts it.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | manual | needs a real key press in Chrome and a 60 fps recording, scanned frame by frame |
| AC-002 | manual | needs a real key press in Chrome's address bar |
| AC-004 | macos/Tests/InputRouteTests.swift › routes | `swiftc -O macos/Sources/Input/InputRoute.swift macos/Tests/InputRouteTests.swift -o /tmp/rustkey-route-tests && /tmp/rustkey-route-tests` |
| AC-005 | macos/Tests/InputControllerTests.swift › replaces in one insert | `sh scripts/test-input-controller.sh` |
| AC-006 | macos/Tests/TextInjectorTests.swift › selectChangedTail cases | `swiftc -O macos/Sources/Input/InjectionStrategy.swift macos/Sources/Input/TextInjector.swift macos/Tests/TextInjectorTests.swift -o /tmp/rustkey-injector-tests && /tmp/rustkey-injector-tests` |
| AC-007 | macos/Tests/InputControllerTests.swift › passes through | `sh scripts/test-input-controller.sh` |
| AC-008 | macos/Tests/InputControllerTests.swift › reads no text | `sh scripts/test-input-controller.sh` |
| AC-009 | scripts/test-input-method-bundle.sh | `sh scripts/test-input-method-bundle.sh` |
| AC-011 | macos/Tests/SharedSettingsTests.swift › input method re-reads on notice | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/SharedSettings.swift macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/SharedSettingsTests.swift -L rust/target/release -lrustkey_ffi -o /tmp/rustkey-shared-settings-tests && /tmp/rustkey-shared-settings-tests` |
| AC-012 | macos/Tests/InputMenuTests.swift › same items as the app menu | `sh scripts/test-input-menu.sh` |
| AC-013 | macos/Tests/InputMenuTests.swift › no English mode once enabled | `sh scripts/test-input-menu.sh` |
| AC-014 | macos/Tests/InputRouteTests.swift › another source changes nothing | `swiftc -O macos/Sources/Input/InputRoute.swift macos/Tests/InputRouteTests.swift -o /tmp/rustkey-route-tests && /tmp/rustkey-route-tests` |
| AC-015 | macos/Tests/InputRouteTests.swift › not enabled types as today | `swiftc -O macos/Sources/Input/InputRoute.swift macos/Tests/InputRouteTests.swift -o /tmp/rustkey-route-tests && /tmp/rustkey-route-tests` |
| AC-016 | manual | needs selecting the input source with Rustkey quit |
| AC-010 | macos/Tests/InputRouteTests.swift › budget | `swiftc -O macos/Sources/Input/InputRoute.swift macos/Tests/InputRouteTests.swift -o /tmp/rustkey-route-tests && /tmp/rustkey-route-tests` |

## Definition of Done

- [ ] README and docs updated where behaviour or the privacy claims changed
- [ ] The change's record links the PRD section it implements
- [ ] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists)

## Must never break

- Apps outside Chromium and Electron inject exactly as today (Terminal, Cursor, Adobe, Word, TextEdit, Spotlight).
- Until Rustkey's input source is enabled, Rustkey works exactly as today (with the one-letter Chromium path), menu bar item included.
- Other input methods (Pinyin, Japanese) still get their keys untouched and end the word (`CurrentInputMethod`).
- No keystroke or document text is logged, persisted or read; the input method reads only the caret's range (Constitution §III).
- Escape restore, Backspace recompute, abbreviations, and learned words behave the same in Chromium apps.
- A word begun through one path (tap or input method) is never continued by the other without a reset.
- Settings, learned words and abbreviations have one source of truth (Rustkey's defaults domain and its Application Support files); the input method never writes Rustkey's defaults.
- Every action of today's menu but VI/EN stays reachable: Settings…, Quit, the Accessibility fix, the update download; English stays one keystroke away (macOS's source switch).

## Failure modes

- The routing flips mid-word (focus moves from Zalo to the address bar, or the source changes) → the word ends (engine reset), like a click today → AC-004.
- A client with no usable caret (`NSNotFound`) → the fallback → AC-006.
- Chrome repaints even on `insertText` → B1's gate stops the feature before the rest is built → AC-001.
- Upgrade: an install in `/Applications` keeps its path and Accessibility grant; first run adds the link and explains the input-source step → AC-009 and the README.
- The input method and Rustkey disagree on a setting (a notification lost, Rustkey not running) → the input method re-reads on activation, and Rustkey not running is started → AC-011, AC-016.
- An older input-method copy in `~/Library/Input Methods` after an update → replaced when older → AC-009.
- Decomposed or non-BMP text, where scalars and UTF-16 differ → the synthetic path until the FFI reports UTF-16 lengths → AC-005.

## Out of scope

- Electron apps (Orca, Zalo desktop, VS Code, Cursor): cut after B1, a later change; they keep the tap. (The cut criterion was Orca's no-flash check.)
- Web terminals inside Chrome (xterm.js pages): a known limitation, the same failure as Orca's terminal.
- Routing other apps through the input method (the Messenger desktop app is native).
- Marked-text composition (underlined pre-edit).
- Chrome's address bar on the synthetic path beyond today's fallback.
