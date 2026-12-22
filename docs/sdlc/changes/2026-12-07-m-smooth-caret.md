# The caret moves forward only: a replacement retypes just the part that changed

## Why

**Request (verbatim):** "the pointer move left and right when typing, can we make it feels smoothly forward?"

Each transformed key deletes the whole word and retypes it (`vie` + `e` sends 3 backspaces and `viê`), so the caret runs back to the start of the word and forward again on every tone or mark. Deleting only what changed (1 backspace, `ê`) keeps the caret near the end of the word. It also sends fewer events, so there is less pacing in Terminal and Adobe apps. prd.md §7.2 (TextInjector).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The FFI result gains `kept`, the count of characters at the start of the shown word that the replacement leaves as they are; `backspaces` and `text` still describe the whole word | Changing `backspaces`/`text` to the minimal edit | Chromium's select-then-retype selects the whole word with Shift+Option+Left, so it still needs the whole word; the field reports what the engine knows and the shell picks per strategy |
| The shell skips the kept prefix for normal, per-character and slow per-character strategies; select-then-retype stays whole-word | Selecting only the tail in Chromium with Shift+Left | Chromium's inline autocomplete is the reason for that path, and a partial selection there is untested on a real key press (knowledge/gotchas/testing-the-event-tap.md) |
| `kept` counts Unicode scalars (Rust `char`), and the shell trims by `unicodeScalars` | Trimming Swift `Character`s | `backspaces` is already a `char` count; a Swift `Character` can merge scalars (knowledge/gotchas/swift-text-across-the-ffi.md) |

## Acceptance criteria

- **AC-001** Given Telex, when a key transforms the word, then the FFI reports how many leading characters stay: `vie` + `e` → `viê` keeps 2, `viê` + `j` → `việ` keeps 2, `d` + `d` → `đ` keeps 0, Escape on `việ` → `vieej` keeps 2, and Space on `tẽt` → `text` keeps 1; `backspaces` and `text` stay the whole word.
- **AC-002** Given a normal, per-character or slow per-character app, when a word is replaced, then the shell sends `backspaces − kept` deletions and the text after the kept characters (`viê` with 3 backspaces and 2 kept → 1 deletion, `ê`).
- **AC-003** Given Chromium (select-then-retype), when a word is replaced, then the shell still selects and retypes the whole word.
- **AC-004** Given TextEdit, when typing `vieetj` by hand, then the caret never jumps back to the start of the word: it steps back only over the letters from the first changed one (`viêt` + `j` retypes `ệt`) (manual: synthetic input bypasses the tap, knowledge/gotchas/testing-the-event-tap.md).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/ffi/tests/caret.rs › replacements_report_the_kept_prefix | `cargo test --manifest-path rust/ffi/Cargo.toml --test caret` |
| AC-002 | macos/Tests/InjectionStrategyTests.swift › editFailures | `. ./scripts/swift-sources.sh && swiftc -O $injection_strategy_sources macos/Tests/InjectionStrategyTests.swift -o /tmp/rustkey-strategy-tests && /tmp/rustkey-strategy-tests` |
| AC-003 | macos/Tests/InjectionStrategyTests.swift › editFailures | `. ./scripts/swift-sources.sh && swiftc -O $injection_strategy_sources macos/Tests/InjectionStrategyTests.swift -o /tmp/rustkey-strategy-tests && /tmp/rustkey-strategy-tests` |
| AC-004 | manual | manual: needs a real key press in TextEdit |

## Must never break

- What the field shows after every key is unchanged (the `Screen` model in `rust/ffi/tests/ffi.rs`).
- A letter key allocates nothing (`engine_allocs`), and the per-key cost stays within `engine_speed`'s bound.
- The pacing cap still bounds a long replacement (`capFailures`).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README "Injection strategies", CHANGELOG (Unreleased), the FFI doc and `vietkey.h`
- [x] The change's record links the PRD section it implements — ## Why: prd.md §7.2
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the user typed `vieetj` and other words in TextEdit with the rebuilt Rustkey.app and confirmed the caret moves smoothly (AC-004)

## Review

**What fired:** Code (`## Public Surface` adds `VietkeyResult.kept`) and UI (the diff touches `macos/Sources/**`); Security did not (low risk, no sensitive area). Run without asking: low risk.

**Code review (built-in `code-review high`), round 1: PASS.** It traced the letter, Backspace, Escape and word-end paths by hand: `kept` never exceeds `backspaces`, and Rust and Swift count the same unit. Four low findings, none of them a bug:
- CR-1 (low): in the Backspace arm, `kept` named a byte index and then a char count. Fixed: the byte index is now `last`.
- CR-2 (low): `caret.rs` checks five cases in one test. Ticket, not changed: the file is locked after the red step, and the cases are one behaviour (the reported kept prefix) across the replace paths.
- CR-3 (low): the clamp on `kept` in `InjectionStrategy.edit` handled a case the engine can't produce. Removed.
- CR-4 (low): the FFI doc tied `kept` to REPLACE only and didn't name the unit. Fixed in `lib.rs` and `vietkey.h`: both replace actions, Unicode scalars.

**UI review (`sdlc:ui-reviewer`), round 1: PASS.**
- Medium, unconfirmed: AC-004 and the changelog promised more than the code does. A tone on a vowel with letters after it (`viêt` + `j`) still steps back over those letters. Fixed by rewording AC-004 and the changelog entry; the behaviour is as designed.
- Low: the changelog named only tones and marks; README didn't mention the change. Both fixed (README is a recorded deviation).
- Low, unconfirmed: a user abbreviation saved in decomposed (NFD) form could leave a tail that starts with a combining mark. Ticket: the engine's own output is precomposed, and this is an edge of user data, not of this path.

**Tickets:** split `caret.rs` into one test per case; check NFD abbreviations under the trimmed path.

**Measurement (constitution §IV):** `engine_speed` (release, `--test-threads=1`) passes the 85 ns bound 3 of 3 runs on the M4; `engine_allocs` passes. Run in parallel with verify, both base and change exceeded it (noise).

**Drift:** README.md (deviation logged). **Manual:** AC-004, a real key press in TextEdit.
