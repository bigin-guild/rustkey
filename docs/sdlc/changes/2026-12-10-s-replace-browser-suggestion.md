# A replacement in the address bar takes Chrome's suggestion with it

## Why

**Request (verbatim):** "trường hợp này cũng gây ra lỗi khác tương tự là nếu mình viết rust với 2 chữ s thì phía sau sẽ có thêm key.bigin.vn và khi enter thì sẽ thành russtkey.bigin.vn, hoặc trường hợp 1 chữ s thành rút và enter thì sẽ thành rútkey.bigin.vn". It follows the address-bar check of 0.5.2, where `vn` + Space gave `Việt Nam express.net`.

**Proof:** in Chrome's address bar with the Rustkey input source, read key by key through Accessibility (value and selected range):

| Key | Field | Selected |
|---|---|---|
| `r` | `rustkey.bigin.vn` | `ustkey.bigin.vn` |
| `u` | `rustkey.bigin.vn` | `stkey.bigin.vn` |
| `s` | `rústkey.bigin.vn` | nothing |
| `s` | `russtkey.bigin.vn` | nothing |
| `t` | `ruststkey.bigin.vn` | nothing |

Chrome keeps a selected inline suggestion as plain text when `insertText(_:replacementRange:)` replaces letters before it. `InputControllerTests › suggestionFailures` failed with `("ê", {2, 1})` and `("Việt Nam", {0, 2})`.

**Root cause:** `InputKeyHandler.handle` replaces only the changed letters before the caret (`caret − span`, `span`) and leaves the selection after it, as [2026-12-08-l-chromium-input-method](2026-12-08-l-chromium-input-method.md) decided ("the address bar's selected suggestion is left to Chrome"). That change's B1 check read recordings, not the field's text, so the suggestion turning into text went unseen.

PRD: [§ 7 Swift Shell](../prd.md#7-swift-shell--thiết-kế-chi-tiết) (the input method in Chromium browsers).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The replacement range also covers the selection after the caret: (`caret − span`, `span + selection length`) | leave the suggestion to Chrome (the 2026-12-08 decision) | a typed key replaces a selection; Chrome keeps the suggestion as text otherwise, and Return then opens `rútkey.bigin.vn` |
| Same for a word-end replacement (a shortcut or English restore before Space or Return) | only letter keys | `vn` + Space gave `Việt Nam express.net` the same way |
| Only the input method path changes | the tap path in Chrome under ABC | the user types through the Rustkey input source; the tap path selects letters with Shift+Left and is a separate check |

## Acceptance criteria

- **AC-001** With a selected suggestion after the caret, a replacement while typing covers the changed letters and the suggestion: `vie` + `e` with 5 selected inserts `ê` over (2, 6); `vn` + Space with 11 selected inserts `Việt Nam` over (0, 13).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/InputControllerTests.swift › suggestionFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/InputMethod/InputKeyHandler.swift macos/Sources/Input/InputRoute.swift macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/InputControllerTests.swift -L rust/target/release -lrustkey_ffi -framework Carbon -o rust/target/input-controller-tests && rust/target/input-controller-tests macos/InputMethod` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased); the README doesn't describe the suggestion; no privacy claim changes (the range read is the same `selectedRange()`)
- [x] The change's record links the PRD section it implements — prd.md § 7, linked in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the built input method in ~/Library/Input Methods, Chrome's address bar read through Accessibility key by key, 2026-12-10: `russt` → `rust` with Chrome's new suggestion `key.bigin.vn` selected, `rust` → `rút` with none, `vn` + Space → `Việt Nam `

## Must never break

- Without a selection, the insert covers exactly the changed letters, as before (`InputControllerTests › oneInsertFailures`).
- A field whose caret can't hold the change still gets the key as typed.
- The input method reads no text from the field: only the caret and selection range.

## Out of scope

- Whether Chrome offers a new suggestion after the replacement: that is Chrome's.
- The tap path in browsers under ABC.

## Review

No review ran: no trigger fired.
