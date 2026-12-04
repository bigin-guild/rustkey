# Uppercase typing

## Why

**Request (verbatim):** "Uppercase isn't converted" — the README limitation: typing with Shift or Caps Lock passes keys through, so `VIEEJT` stays raw instead of becoming `VIỆT`.

Capitalised names and all-caps text are everyday Vietnamese (`Hà Nội`, `VIỆT NAM`), and today every shifted key ends the word and passes through untransformed. The Telex transforms in prd.md §5.2 must apply whatever the letter case.

**The user's words:** chosen from the open limitations while the signing certificate is pending.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The engine keeps each letter's case and runs Telex on the lowercase letter; render puts the case back on the composed letter (`đ` → `Đ`, `ệ` → `Ệ`) | Lowercasing in the shell and uppercasing the whole word after | Mixed case (`Hà`, `iPhone`) needs case per letter; the shell must hold no transform logic (constitution I) |
| A key consumed as a mark (tone key, the second `a`/`e`/`o`/`d`, `w`) takes the case of the letter it marks, whatever its own case; a key that becomes a literal letter keeps its own case | Requiring both keys of a pair to share a case | Holding Shift for only part of `AA` or typing `VieEt` must still compose |
| Shift or Caps Lock alone no longer passes a key through; Control, Option and Command still do | Handling Caps Lock only | Shift-held capitals are the common case; the other modifiers are shortcuts and must stay untouched |
| The English list is matched case-insensitively and the restore returns the keys as typed (`Text`, `BUILD`) | Lowercasing the restored word | The user's capitals are part of what they typed |

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** prd.md §5.2: Given Telex typed in capitals (`VIEETJ`, `DDUWOWNGF`, `NAM`), when the word ends, then it reads `VIỆT`, `ĐƯỜNG`, `NAM`.
- **AC-002** prd.md §5.2: Given a word in mixed case (`Vieetj`, `Ddaf`, `Nooij`, `VieEtJ`, `Hoaf`, `Dduwowngf`), when the word ends, then each letter keeps the case it was typed in and the marks still apply: `Việt`, `Đà`, `Nội`, `Việt`, `Hòa`, `Đường`.
- **AC-003** prd.md §5.2: Given Shift held or Caps Lock on, when the user types `V I E E J T` through the C ABI, then the field reads `VIỆT`; with Control, Option or Command held, the key still passes through untouched and ends the word.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | `rust/engine/tests/uppercase_corpus.rs` › `ac_001_all_caps` | `cargo test --manifest-path rust/engine/Cargo.toml --test uppercase_corpus ac_001` |
| AC-002 | `rust/engine/tests/uppercase_corpus.rs` › `ac_002_mixed_case` | `cargo test --manifest-path rust/engine/Cargo.toml --test uppercase_corpus ac_002` |
| AC-003 | `rust/ffi/tests/uppercase.rs` › `ac_003_shift_and_caps_lock_transform` | `cargo test --manifest-path rust/ffi/Cargo.toml --test uppercase ac_003` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — the Limitations paragraph no longer claims capitals pass through; a new Capitals section describes Shift, Caps Lock and per-letter case
- [x] The change's record links the PRD section it implements — AC-001–AC-003 cite prd.md §5.2; the English-case line cites §6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type "VIEETJ NAM Hoaf Ddaf Text BUILD CERT"` prints `VIỆT NAM Hòa Đà Text BUILD CERT`; `Rustkey.app` rebuilt with the change

## Must never break

- Lowercase typing renders exactly as before (the existing corpora stay green).
- Escape returns the exact keys typed, with their case.
- An English word typed with capitals (`Text`, `BUILD`, `CERT`) comes back with its case at word end (prd.md §6.1); today that holds only because capitals are never transformed, so a regression test (`english_words_keep_their_case`) guards it once they are.
- Secure Input and the Control, Option and Command shortcuts pass every key through untouched.
- The key-decision path stays under 1 ms (performance tests).

## Out of scope

- Abbreviations typed in capitals (`VN`); expansions still match the lowercase shortcut only.
- Non-US keyboard layouts (the other half of the README limitation).
- Shifted digits and punctuation, which are not in the keycode table and still end the word.

## Review

No review ran: low risk, no trigger fired (no public surface, 3 source files, no UI path); every AC red then green (verify.py). FFI contract note (constitution, Development Workflow): vietkey_process_key now transforms letter keys with Shift or Caps Lock instead of passing them through; its signature is unchanged and the Swift shell, its only caller, needs no change (test-shell.sh passes). The engine and FFI latency tests still pass. Deviations: one test-change on the uppercase corpus (two wrong rows) and the English-case criterion moved to must-never-break because it could not be red.
