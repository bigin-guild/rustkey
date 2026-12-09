# Telex and VNI in the menu bar menu

## Why

**Request (verbatim):** "thêm trên menu chính cho phép chuyển đổi giữa telex và vni"

Switching between Telex and VNI today means opening Settings → Typing. The menu bar menu gets the two methods under the language items, the current one checked, so the switch is one click.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Two items, "Telex" and "VNI", after the language items and the shortcut hint, with a separator before them | a submenu "Input method ▸" | one click, like the language items; the menu stays short |
| The titles are the methods' names, the same in English and Vietnamese, without Settings' examples | "Telex (aa → â, s → á)" | a menu item never wraps; the names are what users know |
| Choosing calls `AppState.setInputMethod`, the Settings path | its own code path | saved, sent to the engine and to the Rustkey input source the same way |

## Acceptance criteria

- **AC-001** The menu lists "Telex" and "VNI", the current method checked (Telex on a new install); choosing VNI checks it, saves it and typing `a1` gives `á` at once; choosing Telex switches back.
- **AC-002** End to end: in the built app the menu shows both items under English (EN), and choosing VNI changes Settings → Typing's picker too.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/MenuTests.swift › inputMethodMenuFailures | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Tests/MenuTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/menu-tests && rust/target/menu-tests` |
| AC-002 | manual | the menu is an `NSStatusItem` menu, built only in the running app |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (menu bar), design-system.md, CHANGELOG; no new data flow
- [x] The change's record links the PRD section it implements — prd.md § 7, linked below
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the user tried the menu in the built app (VNI, then a1 in TextEdit, Settings agrees) and confirmed it, 2026-12-09

PRD: [§ 7 Swift Shell](../prd.md#7-swift-shell--thiết-kế-chi-tiết) (the menu bar).

## Must never break

- The language items (VI, EN) and their check mark, the shortcut hint, Settings and Quit stay as they are.
- Settings → Typing's input method picker and the menu always agree.

## Out of scope

- The tone style in the menu.

## Review

- **Recommended and chosen:** UI, because the diff touches `areas.ui` (`macos/Sources/**`); chosen by the trigger list (S).
- **Verdicts:** UI → `.sdlc/.work/findings/2026-12-09-s-menu-input-method/ui-reviewer-r1.md` PASS.
- **Fixed:** design-system.md names the shortcut hint before the separator; the CHANGELOG list is tight again (both lows, in passing).
- **Tickets:** a heading item ("Input method") over the Telex/VNI group, if VoiceOver users find the two checked groups confusing (low; `NSMenuItem.sectionHeader` needs macOS 14).
- **Drift and manual checks:** none; AC-002 tried by the user in the built app and confirmed, 2026-12-09.

