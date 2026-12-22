# Typing follows the keyboard layout

## Why

**Request (verbatim):** "fix all items, except 7 as accepted" — audit item 6: non-US keyboard layouts: map letters by the character the layout produces instead of US keycodes, or fall back safely.

The engine reads US key positions. On AZERTY, the key labelled `a` is the US `q` position, so `a` + `a` types `qq`, and a Telex `s` tone key is the `o` key on Dvorak: Rustkey changes letters the user never typed. This makes the letter the engine sees the one the active layout prints, so any Latin layout (AZERTY, QWERTZ, Dvorak, Colemak) types Vietnamese by the letters on its keys.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The shell translates each keycode through the active layout (`UCKeyTranslate` for the held Shift and Caps Lock, no dead keys) and passes the character with the keycode to a new FFI call, `vietkey_process_char` | Reading `CGEventKeyboardGetUnicodeString` from the tapped event; detecting non-US layouts and switching to English | The event's string is not reliably filled at the HID tap; switching off would leave AZERTY users without Vietnamese |
| The FFI decides what the character means (a letter, a word end, or anything else) | Mapping in Swift | Constitution § I: the shell holds no input logic |
| Space, Return, Backspace, Escape and the keypad stay keyed by keycode | Translating them too | They are the same keys on every layout; the keypad keeps US typing unchanged |
| A word end is judged by the character the app receives (a table per Shift and Caps Lock state); a letter's case still comes from the flags | Classifying by the unshifted character | AZERTY's Shift+`é` types `2` and must end the word like any digit |
| Character 0 (no layout data at all) falls back to the US keycode table; a key the layout can't give as one character is U+FFFD and passes | Passing every key through; reading an untranslatable key as US | A missing layout keeps today's behaviour; a real layout's key is never read by its US letter |
| The tables are cached per layout; the current layout and keyboard type are compared on every key (about 2.5 µs) and the tables rebuilt on a change | The system's layout-change notification; translating on every key | A menu-bar app is never active, so the notification can arrive late or not at all; the key path stays a table lookup (Constitution § IV) |

## Acceptance criteria

- **AC-001** Given the AZERTY layout's characters, when the user types the letters `v i e e j t` (on whatever keys carry them), then the field shows `việt`.
- **AC-002** Given a non-ASCII letter from the layout (`é`, `ç`, Cyrillic `д`), then the key passes through untouched and the word in progress ends without a replacement.
- **AC-003** Given an ASCII digit or punctuation character from the layout, then it ends the word as Space does today (an English word is restored).
- **AC-004** Given character 0 (no layout data), then the keycode is read as on the US layout.
- **AC-005** Given the French (AZERTY) layout, the shell's translation gives `a` for the US `q` key and `q` for the US `a` key; Dvorak gives `o` for the US `s` key; US gives `a` for keycode 0.
- **AC-006** Given a hundred thousand keys through `vietkey_process_char`, then each takes under 1 ms.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/ffi/tests/layouts.rs › azerty_letters_type_vietnamese | `cd rust/ffi && cargo test --test layouts azerty_letters_type_vietnamese` |
| AC-002 | rust/ffi/tests/layouts.rs › a_non_ascii_letter_passes_and_ends_the_word | `cd rust/ffi && cargo test --test layouts a_non_ascii_letter_passes_and_ends_the_word` |
| AC-003 | rust/ffi/tests/layouts.rs › a_digit_or_punctuation_character_ends_the_word | `cd rust/ffi && cargo test --test layouts a_digit_or_punctuation_character_ends_the_word` |
| AC-004 | rust/ffi/tests/layouts.rs › no_character_falls_back_to_the_us_keycode | `cd rust/ffi && cargo test --test layouts no_character_falls_back_to_the_us_keycode` |
| AC-005 | macos/Tests/KeyLayoutTests.swift › translatesThroughTheLayout | `mkdir -p rust/target && swiftc -O macos/Sources/Input/KeyLayout.swift macos/Sources/Input/InputRoute.swift macos/Tests/KeyLayoutTests.swift -framework Carbon -o rust/target/key-layout-tests && rust/target/key-layout-tests` |
| AC-006 | rust/ffi/tests/layouts.rs › characters_stay_within_the_key_budget | `cd rust/ffi && cargo test --release --test layouts characters_stay_within_the_key_budget` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README "Keyboard layouts" replaces the US-only limitation
- [x] The change's record links the PRD section it implements — [prd.md §4](../prd.md#4-luồng-dữ-liệu-khi-gõ-phím) (the key path) and §7.1 EventTapManager
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — partly: not typed by hand on AZERTY, since switching this Mac's input source is the user's call. The app builds; the Swift tests translate through the real French, Dvorak and US layout data installed here and check the live layout reads as stable between keys; the FFI tests type `việt` from AZERTY characters

## Review

- **Recommended and chosen:** code (the change exports `vietkey_process_char`) and UI (the diff touches `macos/Sources`); chosen by the trigger list, not asked (low risk). Security did not fire.
- **Verdicts:** code → `.sdlc/.work/findings/2026-12-04-m-keyboard-layouts/code-reviewer-r1.md` FAIL, `code-reviewer-r2.md` PASS; UI → `ui-reviewer-r1.md` FAIL, `ui-reviewer-r2.md` PASS
- **Fixed:** CR-1 (the layout-change notification is held back from a menu-bar app): the layout is compared on every key instead (`CurrentKeyLayout`, about 2.5 µs); CR-2 (an untranslatable key was read by its US letter): it is U+FFFD and passes; CR-3/U-2 (word ends judged by the unshifted character): a table per Shift and Caps Lock state; CR-4/U-1 (keypad keys changed US typing): the keypad stays keyed by keycode; CR-5 (keys queued before the notification): gone with CR-1; CR-6: the keyboard type is re-read with the layout; round 2's CR2-1 (live layout stable between keys), L-1 (Caps Lock) and L-3 (Swift lookup timing), with tests in `macos/Tests/KeyLayoutReviewTests.swift` and `rust/ffi/tests/layouts_review.rs`; U-3, U-5, U-6 and dead keys explained in README; the decisions above corrected to match the code (M-1, CR2-2)
- **Tickets:** CR-7/U-4 — dead-key composition (AZERTY `^` + `e`) isn't tracked, so a dead key ends the word; U-3 — Settings and the menu still say "Option+Z" on layouts where that key is labelled W or Y
- **Drift and manual checks:** deviation for the two review test files and the move from the notification to a per-key check; not typed by hand on AZERTY (see Definition of Done)

## Must never break

- US-layout typing is unchanged (the whole FFI suite still runs through `vietkey_process_key`).
- Secure Input, Control, Option and Command still pass every key through and drop the word.
- The 1 ms key-decision budget.

## Failure modes

- No layout data (some input sources) → AC-004.
- A non-Latin layout → AC-002: Rustkey stays out of the way.
- The user switches layout while typing → the next key reads the new layout and the word in progress is dropped.

## Out of scope

- Option+Z follows the key position, not the letter, on non-US layouts (the Globe key is unaffected).
