# English auto-restore

## Why

**Request (verbatim):** "Auto-restore tiếng Anh (PRD §6): when Telex would mangle an English word typed as if it were Vietnamese (text → tẽt, expect → expêct, window → wińdow), detect it and restore the raw English word automatically on word end, without the user toggling VI/EN. Follow the PRD's three mechanisms in §6 and its ≥95% accuracy target."

Typing an English word with the Telex engine on turns it into a Vietnamese-looking string (`text` → `tẽt`), and today the user must press Escape for every such word. This change implements prd.md §6.1 mechanism 1 — automatic detection at word end — so an English word comes back as typed without toggling VI/EN. It serves the ≥95% English-restore target in prd.md §1.3.

**The user's words:** chose auto-restore as the next feature. This change takes one mechanism: mechanisms 2 (learned words, personal dictionary) and 3 (per-app mode memory, mode shortcut) need shell state, persistence and a menu bar, and are separate changes.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Decide at word end (Space or Enter) against the typed keys, and restore those keys | Restoring as soon as the word turns invalid mid-word | prd.md §6.1 says restore when Space is pressed; a word is only complete when it ends, so there is no mid-word flicker and no guess about a prefix that a Vietnamese rhyme would still complete |
| Two layers: the embedded English list first, then Vietnamese syllable validation | The list alone; validation alone | prd.md §6.1's order: `text` renders as a valid Vietnamese syllable (`tẽt`), so only the list can catch it; `build` and `script` are caught by structure alone |
| One list file for both the confusion and technical layers | Two files | The layers behave identically (a hit restores); splitting them adds a file without changing a decision |
| A new, additive FFI action `REPLACE_AND_PASS` | Making the replacement text `"text "` and swallowing the key | The user's own Space or Enter must reach the app, so app semantics are kept, the injected text stays one word, and no synthetic newline is needed |
| Restore only when the rendered word differs from the typed keys | Replacing even unchanged words | An unchanged word is already right; replacing it injects for nothing and costs latency |
| Keep the list in `data/english_words.txt`, compiled in with `include_str!` | A file loaded at runtime | The engine must not touch the filesystem (constitution § I); the list still reads and reviews as data |

**Bug:** not a bug.

**Proposals not asked for:** none. Learned words, a personal dictionary, per-app VI/EN memory, the Option+Z toggle and a menu-bar state indicator are prd.md §6.1 mechanisms 2–3: separate changes.

## Acceptance criteria

- **AC-001** prd.md §6.1 (confusion list): Given an English word on the embedded list (`text`, `expect`, `window`, `sort`), when the user types it and ends the word with Space or Enter, then the typed word appears unchanged instead of its Telex rendering.
- **AC-002** prd.md §6.1 (phonotactics): Given an English word absent from the list whose rendering is not a valid Vietnamese syllable (`build`, `script`, `help`), when the user ends the word, then the typed keys are restored.
- **AC-003** prd.md §6.1, constitution principle VI: Given a Vietnamese word (`vieejt`, `dduwowngf`, `giuwx`, `quyeets`), when the user ends the word, then the Vietnamese rendering stands and no typed keys replace it.
- **AC-004** prd.md §6.1: Given a word Telex left unchanged (`xin`), when the user ends the word, then nothing is replaced.
- **AC-005** prd.md §6.1, §4: Given a restorable word, when Space or Enter arrives, then the C ABI reports the typed keys and the shell lets the original ending key through.
- **AC-006** prd.md §6.1: Given `rustkey type "text "` on the CLI, then the output is `text`, so the restore is visible without the GUI.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/auto_restore_corpus.rs` › `ac_001_known_english_words` | `cargo test --manifest-path rust/engine/Cargo.toml --test auto_restore_corpus ac_001` |
| AC-002 | `rust/engine/tests/auto_restore_corpus.rs` › `ac_002_invalid_vietnamese_syllables` | `cargo test --manifest-path rust/engine/Cargo.toml --test auto_restore_corpus ac_002` |
| AC-003 | `rust/engine/tests/auto_restore_corpus.rs` › `ac_003_vietnamese_words_stay` | `cargo test --manifest-path rust/engine/Cargo.toml --test auto_restore_corpus ac_003` |
| AC-004 | `rust/engine/tests/auto_restore_corpus.rs` › `ac_004_unchanged_words_pass` | `cargo test --manifest-path rust/engine/Cargo.toml --test auto_restore_corpus ac_004` |
| AC-005 | `rust/ffi/tests/ffi.rs` › `auto_restore_keeps_the_terminator` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi auto_restore_keeps` |
| AC-006 | `rust/engine/tests/cli.rs` › `type_prints_the_restored_word` | `cargo test --manifest-path rust/engine/Cargo.toml --test cli type_prints_the_restored_word` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README's "English words" section; `rust/engine/tests/corpus/known_limitations.tsv`
- [x] The change's record links the PRD section it implements — AC-001–AC-006 cite prd.md §6.1; AC-005 also §4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "text "` prints `text`, `"text expect window build "` prints all four as typed, and `"vieejt "` still prints `việt`

## Must never break

- A Vietnamese word the engine rendered is never replaced by its raw keys at word end (constitution § VI).
- Escape still restores the exact raw keys of the current word.
- The key-decision path stays under 1 ms and the buffer holds nothing but the current word.
- Secure Input and non-input chords still pass untouched and drop the word.
- The ending key is never swallowed when no replacement is made.

## Failure modes

- The list misses an English word that renders as a valid Vietnamese syllable → that word keeps its Telex rendering; it is a known limitation, fixed by Escape or by adding it to the list.
- Syllable validation misses a rare Vietnamese rhyme → AC-003's corpus catches it; the fix is a corpus row and a rule, not a silent pass.
- The shell injects the restore but fails to let the terminator through → AC-005 checks the FFI flag, and the shell's pass path is in `KeyProcessor`.

## Out of scope

- Learned words and a personal dictionary (prd.md §6.1 mechanism 2): needs persistence in the shell.
- Per-app VI/EN memory and the Option+Z mode shortcut (§6.1 mechanism 3): needs app profiles, a menu bar and a settings surface.
- Undoing a whole English sentence (§6.3 keeps it off by default).
- English words that are also valid Vietnamese syllables and are absent from the list (§6.3); Escape remains their path.
- Uppercase input, VNI, and a user-editable word list.

## Review

- **Recommended and chosen:** code and UI, because `## Public Surface` is not none (`Engine::end_word`, `VietkeyAction::ReplaceAndPass`) and the diff touches `areas.ui` (`macos/Sources/Input/KeyProcessor.swift`); chosen by the trigger list, low risk.
- **Verdicts:** built-in code review r1 → `.sdlc/.work/findings/2026-12-04-m-auto-restore/code-reviewer-r1.md` → FAIL (R1-1, R1-2 high; R1-3–R1-6 low); sdlc:code-reviewer r2 → `code-reviewer-r2.md` → FAIL (R2-1 high; R2-2–R2-5 low); r3 → `code-reviewer-r3.md` → FAIL (R3-1 high); r4 → `code-reviewer-r4.md` → FAIL (R4-1 high; R4-2 low); r5 → `code-reviewer-r5.md` → PASS. The user granted each round past the cap (Review cap). ui-reviewer r1 → `ui-reviewer-r1.md` → PASS (no UI surface).
- **Fixed:** R1-1/R2-1/R3-1 the English list overrode a real Vietnamese word — every colliding entry (`max`, `six`, `nest`, `these`, `list`, `box`, `rust`, `this`, `sir`, `tree`, …) was dropped, each pinned by an AC-003 row, and `every_list_entry_is_triaged` now fails a new entry whose rendering is a valid syllable unless it is explicitly allowed; R1-2 a final consonant after a glide-final rhyme is rejected (except `uynh`/`uych`), proven by the `music`/`basic`/`toxic`/`mosaic`/`huynhf`/`huychj` rows; R4-1 the Telex `oo` escape is a valid rhyme, proven by `xooong → xoong` and `booong → boong`; R1-3 AC-002 rows all transform and AC-004 asserts `end_word().is_none()`; R1-4 the CLI ends its final word; R1-5 the FFI module doc names REPLACE_AND_PASS; R1-6 the private comment is a `//`; R2-2 the `uynh`/`uych` exception has rows; R2-3 the CLI test uses no trailing space; R2-5 the `KeyProcessor` doc matches its return contract; R4-2 the inert `view` allowlist entry is gone.
- **Tickets:** none. R2-4's stale-looking lock hash is the intended design (`state.py lock` keeps the first red hash so a later run cannot re-lock a weakened test); the two `test-change` deviations and their `red --at` runs cover the changed test files. A Swift-level test of REPLACE_AND_PASS has no harness until the app bundle gets one.
- **Drift and manual checks:** the Deviations list the two `test-change` entries (`auto_restore_corpus.rs`, `cli.rs`, both re-red at the feature's Base). AC-006 was tried by hand through the CLI (`rustkey type "text"` → `text`, `"vieejt "` → `việt`); `make app` builds and ad-hoc signs the bundle. The UI review found no UI surface.
- **Lessons filed:** [English list collisions](../../../knowledge/gotchas/english-list-collisions.md); [recurring defects](../recurring-defects.md) — the list overriding Vietnamese words, and Telex escapes read as invalid syllables.


