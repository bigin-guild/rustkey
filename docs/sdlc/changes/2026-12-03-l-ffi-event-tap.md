# FFI bridge and minimal event tap: type Vietnamese in TextEdit

## Why

**Request (verbatim):** prd.md §11's Week 3 row: "FFI + EventTapManager tối giản — gõ được tiếng Việt trong TextEdit".

The engine already decides what a keystroke should show, proven by the TSV corpus, but nothing outside a CLI can call it. This change exposes the engine through a C ABI and builds the smallest macOS app that taps keys, calls the engine and injects the transformed word into the focused field, so the end-to-end path is proven in TextEdit before the per-app strategies arrive. It is the first user-visible input experience: typing `vieejt` should leave `việt`, with no underlined composition and no raw keys left behind.

**The user's words:** None asked — prd.md §4 (data flow), §7.1–§7.2 (event tap and injection), §9 (privacy) and §11 (roadmap) settle the architecture and this phase's scope; the implementation choices the spec leaves open are recorded in Decisions.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A new `rust/ffi` crate (`staticlib` + `rlib` for its tests) depends on `rustkey-engine` | Exporting `extern "C"` from the engine crate | Constitution § I keeps the engine pure and OS-free; prd.md §3 puts the C bridge in its own crate |
| The C ABI takes a macOS keycode, `CGEventFlags` bits and a secure-input flag; keycode mapping and pass/replace decisions live in Rust | Mapping keycodes in Swift | Constitution § I (the shell holds no input logic), prd.md §4 (`vietkey_process_key(keycode, flags)`), and the rules become testable on CI's Linux runner |
| A key passes through when its new word is exactly the previous word plus that character; otherwise the tap consumes it and injects `backspaces + text` | Injecting every key | Pass-through keeps ordinary typing native (undo, shortcuts, latency) and only touches the text when Telex changes the word; prd.md §4's PASS_THROUGH/REPLACE |
| Secure Input is checked now: `IsSecureEventInputEnabled()` is passed in, and the engine clears the word and passes keys through untouched | Deferring all Secure Input work to Week 7 | Constitution § III is non-negotiable ("when Secure Input is enabled, input MUST pass through untouched and MUST NOT be logged"); the menu-bar indicator and guidance stay in Week 7 |
| Build the `.app` with `swiftc` and a `Makefile`; no Xcode project yet | xcodegen + Xcode as prd.md §3 sketches | This machine has Command Line Tools only (no `xcodebuild`), and Week 3's goal is a runnable app; the Xcode project, stable signing and distribution stay out of scope (§8.6, §10) |
| Hand-write `vietkey.h` | Generating it with cbindgen | cbindgen is not installed and the ABI is five declarations; the Swift build compiles against the header, so a mismatch fails the build |
| An accessory app (`LSUIElement`), no Dock icon and no menu bar item | A menu bar icon now | Menu bar and Settings are Week 6 (prd.md §11) |
| Build for the host `aarch64-apple-darwin` | prd.md §10's `x86_64-apple-darwin` first | This machine is Apple Silicon and that Rust target is not installed; Intel/universal is a distribution concern, and the engine stays portable |

**Bug:** not a bug.

**Proposals not asked for:** none. The menu bar, per-app injection strategies, the watchdog timer and Settings SwiftUI are later roadmap phases, not dropped proposals.

## Acceptance criteria

- **AC-001** — prd.md §4, §11: Given the C ABI, when the keycodes for `v i e e j t` are processed, then the injected display is exactly `việt` (the second `e` and the `j` return REPLACE with the whole new word, and `t` passes through).
- **AC-002** — prd.md §4: Given a word Telex does not change (`xin`), when its keys are processed, then every key is PASS_THROUGH and the display is `xin`.
- **AC-003** — prd.md §5.2: Given `hoaf` rendered `hòa`, when Backspace is processed, then it returns REPLACE with 3 backspaces and `hoa`; given `việt`, when Backspace is processed, then it is PASS_THROUGH (the app's own deletion already gives `việ`).
- **AC-004** — prd.md §5.2: Given `vieej` rendered `việ`, when Escape is processed, then it returns REPLACE with the exact raw keys `vieej`, and the next letter starts an empty word.
- **AC-005** — prd.md §5.2: Given a word in progress, when Space or Enter is processed, then it is PASS_THROUGH, the word ends, and the next letter starts a new word.
- **AC-006** — prd.md §7.1, §8.1: Given a word in progress, when a key arrives with Command/Control/Option set, with an unsupported keycode, or while Secure Input is enabled, then it is PASS_THROUGH and the word is cleared, so nothing after it is transformed by the old word.
- **AC-007** — prd.md §5.2: Given `vietkey_init` selects the tone style, when `hoaf` is processed, then the display is `hòa` under old style and `hoà` under new style.
- **AC-008** — prd.md §3, §4: Given the C header and the release static library, when `make app` runs, then it builds a `Rustkey.app` bundle whose binary links both and compiles without a C/Swift signature mismatch.
- **AC-009** — prd.md §11: Given Accessibility permission, when the app runs and `vieejt` is typed in TextEdit, then the field shows `việt`, the synthetic keystrokes are not reprocessed, and typing continues normally afterwards.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/ffi/tests/ffi.rs` › `ac_001_telex_word_reaches_viet` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi ac_001` |
| AC-002 | `rust/ffi/tests/ffi.rs` › `ac_002_plain_word_passes_through` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi ac_002` |
| AC-003 | `rust/ffi/tests/ffi.rs` › `ac_003_backspace_recomputes_the_word` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi ac_003` |
| AC-004 | `rust/ffi/tests/ffi.rs` › `ac_004_escape_restores_the_raw_keys` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi ac_004` |
| AC-005 | `rust/ffi/tests/ffi.rs` › `ac_005_space_and_enter_end_the_word` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi ac_005` |
| AC-006 | `rust/ffi/tests/ffi.rs` › `ac_006_bypass_keys_clear_the_word` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi ac_006` |
| AC-007 | `rust/ffi/tests/ffi.rs` › `ac_007_tone_style_from_init` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi ac_007` |
| AC-008 | manual | no test harness builds a Swift bundle: `make app` is run in Build and its output inspected |
| AC-009 | manual | needs Accessibility, a GUI and a human typing in TextEdit, with synthetic events that a test runner cannot post |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — `README.md` created with build/run, privacy and Limitations; the Out of scope correction for non-US layouts
- [x] The change's record links the PRD section it implements — AC-001–AC-009 cite prd.md §4/§5.2/§7.1/§8.1/§11, and Why cites §11
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type vieejt` → `việt`; with Accessibility granted, typing `vieejt` in TextEdit → `việt` (user-confirmed), and `make app` built the signed bundle

## Must never break

- The engine crate stays free of OS code and external dependencies; the FFI crate is the only bridge (Constitution § I).
- No keystroke or text is logged, persisted, placed on the clipboard or sent over a network; only the current word is held in RAM (Constitution § III, prd.md §9).
- Under Secure Input, keys pass through untouched and the engine's word does not change (Constitution § III).
- Synthetic injection events are never reprocessed by the tap, so a replacement cannot loop (prd.md §7.2).
- Escape restores exactly the raw keys typed for the current word, including keys that produced no visible change (prd.md §5.2).
- The engine's existing tests and corpus stay green; the FFI adds no transform rules (Constitution § I, § II).

## Failure modes

- Arbitrary keycodes, modifier chords, secure input and unknown characters → AC-006; nothing panics.
- The event tap disabled by timeout or user input → the callback re-enables the tap and resets the word (prd.md §8.2); checked by hand in AC-009's session.
- Accessibility permission missing → the app reports how to grant it and exits instead of running a dead tap; revocation while running is Week 7 (prd.md §8.3).
- Concurrent `CGEventTap` callbacks → the FFI state is behind a mutex and injection stays on the tap's run loop (prd.md §7.2).
- Persisted data, a crash mid-write, deploy and rollback: none apply — this change has no I/O and nothing deploys.

## Out of scope

- Per-app injection strategies (Chrome, Terminal, Word, Adobe), AppProfiles, menu bar and Settings SwiftUI — prd.md §11 weeks 4–6.
- The full Secure Input experience (indicator, app name, unblock guidance) and the watchdog timer — Week 7+; only untouched passthrough is built now.
- Detecting Accessibility revocation while the tap runs (prd.md §8.3) — Week 7+.
- Auto-restore, abbreviations, VNI, learned words and personal dictionaries — later roadmap phases.
- Uppercase, non-US keyboard layouts and dead keys: the keycode table assumes US lowercase, so on another layout a keycode is still mapped to its US letter and may be transformed as that letter (recorded in README).
- Xcode project (xcodegen), stable certificate signing, universal/Intel builds, DMG and notarization (prd.md §3, §8.6, §10).

## Review

- **Recommended and chosen:** code and UI, because `## Public Surface` is not none and L always runs code; the diff touches `areas.ui` (`macos/Sources/**`). Chosen by the trigger list (L).
- **Verdicts:** code-reviewer r1 → `.sdlc/.work/findings/2026-12-03-l-ffi-event-tap/code-reviewer-r1.md` → FAIL (H1, H2); r2 → `code-reviewer-r2.md` → PASS (no high; M1r fixed, L1r and L2 tickets). ui-reviewer r1 → `ui-reviewer-r1.md` → PASS (no UI surface; one low ticket).
- **Fixed:** H1 the app now calls `vietkey_init(0)` before the tap starts (`main.swift`); H2 the FFI mirrors the raw keys and Escape passes through when raw keys equal the shown word, otherwise restores them (`lib.rs`, `escape.rs`); M1 and M1r the result buffer is cleared at every word boundary and at the top of every call (tests `ending_a_word_drops_the_result_text`, `a_passing_key_after_escape_drops_the_restored_word`); M2 Escape tests for no word, an untransformed word and a consumed key; M3 `TextInjector.replace` returns success and `KeyProcessor` resets the word on failure; L1 `rust/ffi/tests/performance.rs` (100k calls, under 1 ms per key); L3 README and Out of scope corrected for non-US layouts; FIP1 the no-op tap-disabled mask terms removed; Tg1 a trailing pass-through key before Escape is pinned.
- **Tickets:** L1r no RSS assertion for the FFI wrapper (buffers are word-sized; latency is measured); L2 Accessibility guidance goes to stderr and is invisible via `open` — a GUI alert belongs with the Week 6–7 menu bar (also the UI review's low finding); Tg1 was fixed, not ticketed.
- **Drift and manual checks:** the state file's Deviations lists the workspace lock, the CI workflow regenerated from config, `.gitignore`, and the two new test files. AC-008 is manual: `make app` built and ad-hoc signed `Rustkey.app`. AC-009 is manual: the code review traced the startup path and the injection path (H1 fixed); the end-to-end TextEdit typing is tried by hand at Ship, with Accessibility granted by the user.
- **Lessons filed:** [recurring defects](../recurring-defects.md) — an uninitialized shell/FFI wiring gap and a tap that consumes a key with nothing to restore.

