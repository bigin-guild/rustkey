# Quick Telex: a doubled consonant types its pair

## Why

**Request (verbatim):** "immplement likely worth building list and worth considering list" — item 5 of docs/sdlc/todo.md: "Quick Telex (cc→ch, gg→gi, kk→kh, nn→ng, qq→qu, pp→ph, tt→th) and quick start/end consonants (f→ph, j→gi, w→qu; g→ng, h→nh, k→ch), off by default".

UniKey and OpenKey users type `cc` for `ch` and `nn` for `ng` and expect it from a Vietnamese keyboard (the competitor gap list, user-approved 2026-12-05). The item holds two features that ship on their own, so it is two changes: this one, Quick Telex, and next the quick start and end consonants. It is part of Telex typing, prd.md § 5 (Telex), and Settings' input method, [prd.md § 7.4](../prd.md).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| With Quick Telex on, a consonant key typed right after the same plain consonant makes the pair: `cc` → ch, `gg` → gi, `kk` → kh, `nn` → ng, `pp` → ph, `qq` → qu, `tt` → th, anywhere in the word (`ccos` → chó, `lannf` → làng, `saccj` → sạch). The second letter takes the second key's case (`CCOS` → CHÓ, `Ccos` → Chó) | Only at the start of a word | `nn` → ng and `cc` → ch are mostly final consonants (làng, sạch) |
| The same key a third time undoes the pair, as `aaa` does: `ccc` shows cc in the third key's case, and the word ends as the keys typed (`ccc`, `tttooi`). A tone that only the pair's vowel carried goes with it (`ggf` → gì, then `g` → gg) | No undo | Every Telex transform has one |
| Telex only; VNI is unchanged | Applying it to VNI | VNI users type every letter; the setting names Telex |
| An English word turned into a non-word by the pair comes back as typed at word end, by the existing rules (`apple` → aphle → apple, `attack`, `letter`, `happy`). One ending in `nn` that makes a real syllable stays Vietnamese (`mann` → mang, `conn`, `ann`, `dunn`): listed in known_limitations.tsv, Escape restores it | A separate English check | The invalid-word restore already covers the rest; the user turned the pairs on |
| Off by default. Settings → Typing → Input method gets the toggle "Quick Telex" with the footer "Quick Telex, with Telex only: cc → ch, gg → gi, kk → kh, nn → ng, pp → ph, qq → qu, tt → th", disabled while VNI is chosen (`AppState.quickTelexAvailable`). Stored as `rustkey.quickTelex`; the engine gets it through `vietkey_set_quick_telex` and keeps it across words | On by default | English words with a double consonant would change while typed for every user; UniKey has it off too |
| `Engine::set_quick_telex(on)` and a `quick` flag passed to `Word::press`; the CLI takes `rustkey type --quick keys` for trying it by hand | A third `InputMethod` | It is a Telex option, and Simple Telex (item 6) will be another |

## Acceptance criteria

- **AC-001** Given Quick Telex on, when the user types `ccos`, `ggaf`, `kkoong`, `lannf`, `ppos`, `qqaf`, `ttooi`, `saccj`, then the word shows chó, già, không, làng, phó, quà, thôi, sạch; capitals follow the keys (`CCOS` → CHÓ, `Ttooi` → Thôi); a third key undoes the pair (`ccc` → cc, `tttooi` → ttôi, `CCc` → Cc, `ggfga` → gga); Backspace removes the pair's letters one at a time and Escape gives back the keys typed.
- **AC-002** Given Quick Telex on, when an English word's double consonant is typed and the word ends, then it comes back as typed (`apple`, `attack`, `letter`, `happy`, `connect`), a Vietnamese word still ends as shown (`ccos` → chó), and an undone pair ends as the keys typed (`ccc`, `tttooi`).
- **AC-003** Given Quick Telex off (the default), then a doubled consonant stays two letters (`ccos` → ccó, `ttooi` → ttôi); given VNI with Quick Telex on, then nothing changes (`cco1` → ccó).
- **AC-004** Given the C API, then Quick Telex is off after `vietkey_init`, `vietkey_set_quick_telex(1)` turns it on for every following word and `0` off.
- **AC-005** Given Settings, then "Quick Telex" is off by default, a change persists across launches and reaches the engine at launch, and the toggle is disabled while VNI is chosen.
- **AC-006** Given Settings → Typing, then the toggle and its footer show in English and Vietnamese and the pane fits without scrolling.
- **AC-007** Given a key, then the pair check adds no measurable latency: the engine's key-latency measurement stays within its budget.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/quick_telex.rs › ac_001_a_doubled_consonant_types_its_pair, ac_001_backspace_and_escape (rows AC-001 of quick_telex_cases.tsv) | `cargo test --manifest-path rust/engine/Cargo.toml --test quick_telex ac_001` |
| AC-002 | rust/engine/tests/quick_telex.rs › ac_002_english_words_come_back (rows AC-002) | `cargo test --manifest-path rust/engine/Cargo.toml --test quick_telex ac_002` |
| AC-003 | rust/engine/tests/quick_telex.rs › ac_003_off_and_vni_are_unchanged (rows AC-003) | `cargo test --manifest-path rust/engine/Cargo.toml --test quick_telex ac_003` |
| AC-004 | rust/ffi/tests/quick_telex.rs › ac_004_the_setting_reaches_every_word | `cargo test --manifest-path rust/ffi/Cargo.toml --test quick_telex ac_004` |
| AC-005 | macos/Tests/InputMethodTests.swift › quickTelexIsChosenAndRemembered | `scripts/test-shell.sh` |
| AC-006 | manual | The Typing pane rendered in en and vi and checked by eye; copy covered by `scripts/test-localization.sh`, fit by `SettingsWindowTests` |
| AC-007 | rust/engine/tests/performance.rs › quick_telex_stays_within_budget | `cargo test --manifest-path rust/engine/Cargo.toml --release --test performance quick_telex` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (## Quick Telex, Settings line), CHANGELOG, design-system.md (Typing tab, fixed term Telex nhanh), known_limitations.tsv, todo (item 5 split); no privacy claim changed
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type --quick`: ccos → chó, ggaf → già, kkoong → không, lannf → làng, ppos → phó, qqaf → quà, ttooi → thôi, saccj → sạch, nnuwowcs → ngước, apple/attack/letter/happy/connect as typed, mann → mang; `rustkey type`: ccos, ttooi unchanged; the Typing pane rendered in en, vi and with VNI

## Must never break

- With Quick Telex off, every existing corpus row types as before.
- VNI typing is unchanged.
- Typed text is never logged or stored.

## Out of scope

- Quick start and end consonants (f→ph, j→gi, w→qu; g→ng, h→nh, k→ch): the next change.
- `dd` stays đ; Quick Telex adds no pair for d.

## Review

**What fired:** Code (engine, C API, Swift setting) and UI (a toggle in `macos/Sources/App`). Security didn't fire: risk is low, with no untrusted input reaching a shell, a path or a database, and no typed text stored.

**Round 1.** `sdlc:ui-reviewer` PASS; `sdlc:code-reviewer` FAIL.
- Code H1, fixed: the toggle's disabled state with VNI was untested. `AppState.quickTelexAvailable` drives it, and `InputMethodTests` checks it with Telex and VNI.
- Code M1, fixed: the third key's undo at word end was untested; rows `ccc` and `tttooi` end as typed.
- Code M2, fixed: English words ending in `nn` that make a real syllable (`mann` → mang, `conn`, `ann`, `dunn`) are in known_limitations.tsv and the README.
- Code M3, fixed: `performance.rs › quick_telex_stays_within_budget` times Quick Telex: 0.00045 ms per key (word ends 0.00042 before the change, 0.00043 after; budget 1 ms).
- Code L1, fixed: an undo that leaves no vowel drops the tone (`ggfga` → gga). Code L2, fixed: the undo takes the third key's case (`CCc` → Cc).
- Code F1, F2, fixed: the internal comment style; the record's footer text.
- UI M1, fixed: the footer names Quick Telex and says it works with Telex only ("Quick Telex, with Telex only: …"; vi "Telex nhanh, chỉ dùng với Telex: …"), which also explains the disabled toggle (UI M2).
- UI L1, fixed: the design-system paragraph reflowed ("Both radio pickers").

**Round 2.** `sdlc:code-reviewer` PASS. Every round-1 fix confirmed.
- L1, accepted: after a tone-clearing undo, Backspace leaves the tone key in the raw keys (`ggfg`, Backspace, Escape gives `gf`), as plain Telex already does after `ass`.
- L2, accepted: `cccc` ends as `ccc` by the existing run-of-three rule; no row pins it.

**Drift:** in Deviations: AC-003 rows check the word as shown (with the setting off, a non-word already ends as its keys); the C API test expects `ccos` at word end with the setting off; round-1 rows and the disabled-state test; the timing test and the limitations rows; the unit-test calls in auto_restore.rs. The AC-007 red run was recorded with the engine source stashed.

**Lessons filed:** none new.
