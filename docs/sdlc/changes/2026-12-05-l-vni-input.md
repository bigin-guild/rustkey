# VNI input

## Why

**Request (verbatim):** "also check other vedicts to check which features functions should we included in this first version too." — the user chose "VNI input" for the first version.

Rustkey types only Telex. VNI, where digits after a letter add the marks (`a1` → á, `o7` → ơ, `d9` → đ), is the other method Vietnamese typists learn, and many use nothing else. The constitution requires both (§ Product, "Telex and VNI are both required"), and the PRD lists `vni.rs` beside `telex.rs` (prd.md § 3, § 5.2).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| VNI keys follow the PRD and UniKey: 1 sắc, 2 huyền, 3 hỏi, 4 ngã, 5 nặng, 6 circumflex (â ê ô), 7 horn (ơ ư), 8 breve (ă), 9 stroke (đ), 0 removes the tone; a mark key may come anywhere after its vowel (`viet65` → việt) | Marks only right after the vowel | UniKey and every VNI user type marks at the end of the word |
| The same digit twice undoes it and leaves the digit (`a11` → a1, `a66` → a6, `d99` → d9) | No undo | Mirrors Telex's `ss`, so a digit can always be typed |
| A digit with nothing to mark stays a digit (`h2o`, `2024`, `mp3`) | Ending the word | Numbers and codes type as they look |
| In VNI the letters s f r x j w are plain letters, and `aa`, `dd` stay doubled | Mixing both methods | One method at a time is what users choose in Settings |
| At word end, a VNI word that isn't a Vietnamese syllable gets the keys typed, less the second digit of a doubled undo (`abc1` → abc1, `a11` → a1, `win10` → win10); an English word stays as typed | Telex's undo heuristics; dropping every undo key (`win10` → win1, `d9a9` → d9a) | VNI has no letter keys to confuse, so the typed keys are the safe answer; only a doubled digit is plainly an undo |
| VNI lives in `engine/src/telex/vni.rs`, a child module of the word model; `Engine::with_method(style, InputMethod)` picks it; tone placement is shared | A second word model | One model keeps tone placement, Backspace and Escape identical in both methods |
| The FFI takes `vietkey_set_input_method(0 Telex, 1 VNI)`. In VNI a top-row digit (unshifted on the keycode path, or the digit the layout types on the character path) reaches the engine; in Telex it ends the word as today; the keypad passes as today | Reading the method from each key | One setting, like the tone style |
| Settings → Typing gets an "Input method" radio group, Telex or VNI, remembered across launches; Telex stays the default | A menu item | Typing already holds the tone style, the other engine setting |

## Acceptance criteria

- **AC-001** Given VNI, when the user types `vie65t`, `d9u7o7ng2`, `a8n`, `o6n`, `u7`, `d9i`, `a1`…`a5`, `qua1`, `nguye6n4`, `khuyu3`, then the word shows việt, đường, ăn, ôn, ư, đi, á à ả ã ạ, quá, nguyễn, khuỷu.
- **AC-002** Given VNI, when a mark key comes after the rest of the word (`viet65`, `duong792`, `truong72`, `hoa2` in old and new style), then it reaches its vowel: việt, đường, trường, hòa / hoà.
- **AC-003** Given VNI, when a mark key is pressed twice (`a11`, `a66`, `a88`, `o77`, `d99`), then the mark is undone and the digit stays: a1, a6, a8, o7, d9.
- **AC-004** Given VNI and a toned word, when 0 is pressed (`a10`, `vie65t0`), then the tone goes and the other marks stay: a, viêt.
- **AC-005** Given VNI, when a digit has nothing to mark (`h2o`, `2024`, `mp3`, `dd3`, or a horn or breve before a tail no Vietnamese word has: `ob7`, `ab8`), then it stays a digit.
- **AC-006** Given VNI, when Telex keys are typed (`was`, `dd`, `aa`, `oo`), then they stay plain letters.
- **AC-007** Given VNI, when a word ends, then a word that isn't a Vietnamese syllable becomes the keys typed, less the second of a doubled undo digit (`abc1` → abc1, `a11` → a1, `test11` → test1, `h2o` → h2o, `win10` → win10, `abc100` → abc100, `d9a9` → d9a9, `vie65t6` → vie65t6), and a Vietnamese word stays (`vie65t` → việt); after Backspace, the digits that cleared or undid a tone go with the deleted letter (`ba10` ⌫ → b, `test11` ⌫ → test).
- **AC-008** Given the FFI in VNI, when `a` then the `1` key arrive (by keycode, or by character), then the field shows á; Shift+1 still ends the word, also when the layout gives no character; in Telex the `1` key still ends the word.
- **AC-009** Given Settings, when VNI is chosen, then the engine types VNI at once, and a new launch starts in VNI; Telex is the default.
- **AC-010** Given a hundred thousand VNI keys, then each takes under 1 ms.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/vni_corpus.rs › ac_001_vni_marks | `cd rust/engine && cargo test --test vni_corpus ac_001` |
| AC-002 | rust/engine/tests/vni_corpus.rs › ac_002_late_marks | `cd rust/engine && cargo test --test vni_corpus ac_002` |
| AC-003 | rust/engine/tests/vni_corpus.rs › ac_003_repeat_undoes | `cd rust/engine && cargo test --test vni_corpus ac_003` |
| AC-004 | rust/engine/tests/vni_corpus.rs › ac_004_zero_clears_the_tone | `cd rust/engine && cargo test --test vni_corpus ac_004` |
| AC-005 | rust/engine/tests/vni_corpus.rs › ac_005_plain_digits | `cd rust/engine && cargo test --test vni_corpus ac_005` |
| AC-006 | rust/engine/tests/vni_corpus.rs › ac_006_telex_keys_are_letters | `cd rust/engine && cargo test --test vni_corpus ac_006` |
| AC-007 | rust/engine/tests/vni_corpus.rs › ac_007_word_end, ac_007_backspace_takes_its_digits | `cd rust/engine && cargo test --test vni_corpus ac_007` |
| AC-008 | rust/ffi/tests/vni.rs › vni_digits_reach_the_engine | `cd rust/ffi && cargo test --test vni` |
| AC-009 | macos/Tests/InputMethodTests.swift › vniIsChosenAndRemembered | `cargo build --release --manifest-path rust/ffi/Cargo.toml && . ./scripts/swift-sources.sh && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources $test_support macos/Tests/InputMethodTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/input-method-tests && rust/target/input-method-tests` |
| AC-010 | rust/engine/tests/vni_corpus.rs › ac_010_vni_keys_within_budget | `cd rust/engine && cargo test --release --test vni_corpus ac_010` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README "## VNI", Privacy (the input method is stored), English words, Keyboard layouts; design-system Typing and About lines; cask description; CHANGELOG
- [x] The change's record links the PRD section it implements — prd.md § 5.2 (VNI keys), § 3 (`vni.rs`)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type --vni "Tie6ng1 Vie65t co1 da6u1 tu7o7ng2 minh2 2024 h2o"` → "Tiếng Việt có dấu tường mình 2024 h2o", and the reviewers' runs of win10, abc100, d9a9, a11, ob7, ab8; the Typing pane rendered off-screen (not clicked)

## Review

- **Recommended and chosen:** code (public surface: `InputMethod`, `Engine::with_method`, `vietkey_set_input_method`) and UI (the diff touches `macos/Sources`); chosen by the trigger list, not asked (low risk). Security did not fire.
- **Verdicts:** code → `.sdlc/.work/findings/2026-12-05-l-vni-input/code-reviewer-r1.md` FAIL, `-r2.md` PASS (R2-1 rated a fix), `-r3.md` PASS (R3-1 rated a fix), `-r4.md` PASS; UI → `ui-reviewer-r1.md` FAIL, `ui-reviewer-r2.md` PASS
- **Fixed:** R1-1/R1-2 (word end dropped a tone-clearing 0 and scrambled late undo digits): only a doubled digit is dropped; R1-3, R2-1, R3-1 (digits left in the keys after Backspace): the keys that cleared or undid a tone or mark go with a letter; R1-4/U-M1 (Shift+digit with no layout data marked the vowel): the Shift check sits in the US fallback; R1-5 dead digit keycodes; R1-6 `type --vni` with no keys; R1-7 horn and breve need a Vietnamese final; U-M2–M4 About, cask and README name VNI; tests for each in `vni_corpus.rs`, `vni_cases.tsv`, `ffi/tests/vni.rs`, `cli.rs`
- **Tickets:** R2-2 — `a11y` ends as `a1y` and `win11` as `win1` (the doubled-digit rule as accepted); R4 L1 — `an1066` then Backspace leaves `an10` in the keys Escape returns; R4 L2 — `uo7n`, Backspace, `7` gives `ưo7` (Telex does the same); UI — the Input method picker hides its label while Tone shows "Style"; `hoa8` → hoă from the validator Telex shares
- **Drift and manual checks:** deviations for each review round's fixes, the test changes (each re-red at Base) and `scripts/cask.sh`; hand check through the CLI, the Settings pane rendered, not clicked (see Definition of Done)

## Must never break

- Telex typing is unchanged: every existing engine corpus and the FFI suite pass as they are.
- Digits end the word in Telex (`test1` stays `test1`), and the keypad passes as before in both methods.
- Secure Input and English mode still pass every key in both methods.
- The 1 ms key budget (AC-010 and the existing performance tests).

## Failure modes

- A VNI word typed as a code (`a1` meaning "A1") becomes á: Escape restores the keys, as for Telex.

## Out of scope

- Switching the method from the menu or a shortcut, and mixing Telex and VNI keys in one word.
