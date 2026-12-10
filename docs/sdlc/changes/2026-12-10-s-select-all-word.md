# A word typed over Select All in Chrome still makes đ

## Why

**Request (verbatim):** "có lỗi trên chrome, khi chọn tất cả bằng Cmd+A sau đó gõ d9 hoặc dd sẽ không thành đ được"

**Proof:** in a Chrome textarea with the Rustkey input source (0.5.3), keys posted at the HID tap: `dd` gives `đ`, but `dd` after Cmd+A gives `dd`, even with a second's pause. A logging build of the input method showed what Chrome reports:

| Key | `selectedRange()` | Handler |
|---|---|---|
| Cmd+A | (4, 0) | shortcut: next caret unknown |
| `d` | (4, 0), not the selection (0, 5) | passes; expects the next key at 5 |
| `d` | (1, 0) | 1 ≠ 5: taken for a click, word reset, `d` typed |

`InputControllerTests › selectAllFailures` failed with `consumed false, []` for `dd` (Telex) and `d9` (VNI).

**Root cause:** Chrome keeps reporting the caret from before Select All until a key is typed over it. `InputKeyHandler.handle` sets where the word's next key must be from the first key's range, so that stale caret makes the second key look like a click, and the word ends.

PRD: [§ 7 Swift Shell](../prd.md#7-swift-shell--thiết-kế-chi-tiết) (the input method in Chromium browsers).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The first key after a move the handler can't follow (a shortcut, an arrow, Return, a new start) doesn't set where the next key must be; the second key's caret starts the check | special-casing Cmd+A | Chrome's stale caret follows any selection the handler didn't see made; the second key's range is fresh because a key was typed |
| A click between those first two keys goes unseen | reading the field's text to check | the input method reads only the caret and selection (constitution § III); the window is one key after a shortcut, arrow or Return |
| Only the input method path changes | the tap path under ABC | the user types through the Rustkey input source |

## Acceptance criteria

- **AC-001** After Cmd+A, with Chrome still reporting the old caret for the first key, `dd` (Telex) and `d9` (VNI) insert `đ` over the typed `d`, (0, 1), in one insert.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/InputControllerTests.swift › selectAllFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/InputMethod/InputKeyHandler.swift macos/Sources/Input/InputRoute.swift macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/InputControllerTests.swift -L rust/target/release -lrustkey_ffi -framework Carbon -o rust/target/input-controller-tests && rust/target/input-controller-tests macos/InputMethod` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased); the README doesn't describe Select All; no privacy claim changes (the same `selectedRange()` read)
- [x] The change's record links the PRD section it implements — prd.md § 7, linked in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the built input method in ~/Library/Input Methods, Chrome textarea, keys posted at the HID tap, 2026-12-10: Cmd+A + `dd` → `đ` (was `dd`), Cmd+A + `ddi ddi ` → `đi đi `, ` vieet` → ` viêt`; 0.5.3's input method put back afterwards. VNI `d9` checked by the unit test only (the user's setting is Telex)

## Must never break

- A click or paste in the middle of a word ends it (`InputControllerTests › caretMovedFailures`, `clickToLastCaretFailures`).
- Without a selection, the insert covers exactly the changed letters (`oneInsertFailures`).
- The input method reads no text from the field: only the caret and selection range.

## Out of scope

- A first key that is itself replaced after Select All (a sentence capital, Quick consonants' `f` → `ph`): its insert uses the same stale caret. Parked in `docs/sdlc/todo.md`.
- The tap path in browsers under ABC.

## Review

No review ran: no trigger fired.
