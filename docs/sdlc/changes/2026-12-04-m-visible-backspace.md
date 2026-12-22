# Backspace deletes one visible letter

## Why

**Request (verbatim):** "a small issue, when delete, backspace i need double for a char".

**The user's words:** asked whether Backspace should remove one visible letter instead of one raw key; the user chose "Yes — one visible letter (Recommended)".

Typing a composed letter (`â`, `ơ`, `đ`, `việt`) needs extra Backspace presses because the engine popped one raw key at a time: `việt` → `việ` → `viê` → `vie` → `vi`, and `â` → `a` → empty. The user expects one press per visible letter.

**Bug:** pressing Backspace after typing `vieejt` gives `việ`, then `viê` on the next press; a composed letter takes two presses. Root cause: `Engine::press(Backspace)` pops one raw key and re-renders the whole word from the remaining raw keys (`rust/engine/src/buffer.rs`), so a letter built from two keys (or a letter carrying a tone key) takes more than one press.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Backspace removes the last visible letter from the word model (letters + tone) | Popping one raw key (the current behaviour) | The report: the user expects one press per visible letter |
| The engine keeps the visible word and each letter's typed-key provenance; Backspace removes the deleted letter's keys from the raw | Deriving the raw from letters, modifiers and tone after an edit | Canonical synthesis could not reproduce the typed keys after a doubling undo or a tone override (review R1-2); provenance keeps exactly the remaining typed keys |
| The tone stays when the deleted letter did not carry it (`hòa` → `hò`) and is cleared when it did (`việ` → `vi`) | Always clearing the tone | Deleting the untoned `a` must not remove the tone on `o` |
| A Backspace still passes the original key through when the new word is the shown word minus its last letter | Always injecting the replacement | The app's own deletion is exact in the common case; only a shifted rendering (old-style `hoàn` → `hòa`) needs an injection |

**Proposals not asked for:** none. VNI, auto-restore and the shell phases are later roadmap work.

## Acceptance criteria

- **AC-001** — the report: Given `việt`, each Backspace removes one visible letter: `việt` → `việ` → `vi` → `v` → empty.
- **AC-002** — prd.md §5.2: Given `hòa` (the tone on `o`), Backspace renders `hò`, keeping the tone.
- **AC-003** — prd.md §5.2: Given a composed letter, one Backspace removes it whole: `â` → empty, `đ` → empty, `tôi` → `tô`.
- **AC-004** — prd.md §5.2: Given keys that changed nothing visible, Backspace still advances one visible letter: `ass` → `as` → `a`; `qus` (shown `qu`) → `q`.
- **AC-005** — prd.md §5.2: Given `vieejt`, after two Backspaces (shown `vi`), Escape returns the remaining raw keys `vi`.
- **AC-006** — prd.md §4: Given `hoàng`, Backspace passes the key through and shows `hoàn`; the next Backspace, whose old-style rendering `hòa` is not `hoàn` minus its last letter, returns REPLACE with 4 backspaces and `hòa`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/buffer.rs` › `backspace_removes_a_whole_accented_letter` | `cargo test --manifest-path rust/engine/Cargo.toml --test buffer backspace_removes_a_whole_accented_letter` |
| AC-002 | `rust/engine/tests/buffer.rs` › `backspace_keeps_a_tone_on_an_earlier_vowel` | `cargo test --manifest-path rust/engine/Cargo.toml --test buffer backspace_keeps_a_tone_on_an_earlier_vowel` |
| AC-003 | `rust/engine/tests/buffer.rs` › `backspace_removes_composed_letters_whole` | `cargo test --manifest-path rust/engine/Cargo.toml --test buffer backspace_removes_composed_letters_whole` |
| AC-004 | `rust/engine/tests/buffer.rs` › `backspace_after_a_consumed_key` | `cargo test --manifest-path rust/engine/Cargo.toml --test buffer backspace_after_a_consumed_key` |
| AC-005 | `rust/engine/tests/buffer.rs` › `escape_returns_the_keys_left_after_backspaces` | `cargo test --manifest-path rust/engine/Cargo.toml --test buffer escape_returns_the_keys_left_after_backspaces` |
| AC-006 | `rust/ffi/tests/ffi.rs` › `backspace_passes_when_only_the_last_letter_goes` | `cargo test --manifest-path rust/ffi/Cargo.toml --test ffi backspace_passes_when_only_the_last_letter_goes` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README gained an Editing section; the key-position gotcha and the recurring defects record the lessons
- [x] The change's record links the PRD section it implements — AC-001–AC-006 cite prd.md §5.2 and §4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: the ad-hoc signature cannot bind the rebuilt app to the Accessibility entry (TCC log: "Failed to match existing code requirement"; prd.md §8.6, Week 7 stable signing). The Backspace sequences are proven by the engine and FFI tests, and the shell injection path is unchanged from the user-verified typing path

## Must never break

- The key transforms themselves are unchanged: the corpus and the existing transform tests stay green.
- Escape before any Backspace still returns exactly the typed keys, including keys that changed nothing.
- Backspace on an empty word passes through, so the app deletes the previous text.
- Space and Enter end the word.
- The FFI contract (PASS_THROUGH / REPLACE, the backspace count) and the per-app injection strategies are unchanged.
- No keystroke or text is logged, persisted, placed on the clipboard or sent over a network.

## Failure modes

- A tone on a letter that is not deleted → AC-002; a tone on the deleted letter → AC-001/AC-003.
- Keys that changed nothing (`ass`, `qus`) → AC-004.
- A rendering that shifts when a letter goes (old-style `hoàn` → `hòa`) → AC-006.
- Backspace on an empty word → must-never-break; the app owns the deletion.
- Backspace is a buffer edit, not a key transform: the corpus runner feeds only `Key::Char`, so it cannot express a Backspace; `rust/engine/tests/buffer.rs` carries the cases.
- Persisted data, a crash mid-write, deploy and rollback: none apply.

## Out of scope

- Changing what Escape returns before an edit (unchanged from the first feature).
- Deleting a letter from the middle of the word; Backspace only touches the last visible letter.
- VNI, auto-restore, abbreviations and the shell phases — later roadmap work.

## Review

- **Recommended and chosen:** code, because `## Public Surface` is not none (`Engine::raw`); low-risk M, run by the trigger list (built-in review in round 1, then the reviewer).
- **Verdicts:** built-in code review r1 → `.sdlc/.work/findings/2026-12-04-m-visible-backspace/code-reviewer-r1.md` → FAIL (R1-1, R1-2 high; R1-3–R1-5 low); sdlc:code-reviewer r2 → `code-reviewer-r2.md` → FAIL (R2-1 high); r3 → `code-reviewer-r3.md` → PASS (no high, medium or low behaviour finding).
- **Fixed:** R1-1 a pending tone survives a deleted consonant, cleared only when the removed letter carried it; R1-2 per-letter and tone key provenance replaces canonical synthesis, so the raw is the typed keys minus the deleted ones; R1-3 the corpus limitation is recorded; R1-4 a bounded Backspace performance segment; R1-5 comment style; R2-1 `Vec<char>` raw keys with char indices and a non-ASCII test; R2-2 and R2-3 record corrections. The FFI's lib unit tests now share a mutex. FIP-1's stale Handoff line is superseded by a deviation; FIP-2 is corrected by a deviation.
- **Tickets:** none.
- **Drift and manual checks:** the Deviations list the test-change entries (with `red --at 66f0e35`), the performance test, the superseded tone.rs entry and its correction, and the handoff wording. AC-006 is proven by the FFI test; the user-visible Backspace is tried by hand in TextEdit at Ship.
- **Lessons filed:** [key positions are character indices](../../../knowledge/gotchas/key-positions-are-chars.md); [recurring defects](../recurring-defects.md) — the pending-tone rule, derived state losing provenance, and byte indices used as char indices.

