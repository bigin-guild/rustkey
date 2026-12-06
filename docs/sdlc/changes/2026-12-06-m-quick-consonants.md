# Quick consonants: one key for ph, gi, qu at the start and ng, nh, ch at the end

## Why

**Request (verbatim):** "immplement likely worth building list and worth considering list" — the second half of item 5 of docs/sdlc/todo.md: "quick start/end consonants (f→ph, j→gi, w→qu; g→ng, h→nh, k→ch), off by default". Quick Telex, the first half, shipped in #29.

UniKey and OpenKey offer these as "quick start consonant" and "quick end consonant": the letters f, j and w never start a Vietnamese word, and g, h and k never end one alone, so each can stand for a two-letter consonant (competitor gap list, user-approved 2026-12-05). It is Telex typing, prd.md § 5, and Settings' input method, [prd.md § 7.4](../prd.md).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| With Quick consonants on, at the start of a word `f` → ph, `j` → gi, `w` → qu (`fas` → phá, `jaf` → già, `wys` → quý); after a vowel `g` → ng, `h` → nh, `k` → ch (`ag` → ang, `ah` → anh, `sakj` → sạch, `tieegs` → tiếng). The letters appear as the key is typed | Waiting for the next key | Every other Telex transform shows at once |
| One setting, "Quick consonants", for the start and the end | Two settings | Both are one idea, one key for a two-letter consonant; the pane stays short. They can split later if asked |
| A start pair's second letter is lowercase (`Fa` → Pha); an end pair takes its key's case (`AG` → ANG) | Guessing all capitals from the first key | One key can't tell `Fa` from `FA`; a capitalised word is the common case |
| The same key again undoes the pair: `ff` → f, `ww` → w, `agg` → ag, `akk` → ak, the second key an undo key | No undo | Every Telex transform has one |
| Backspace removes a pair at once (`ag` ⌫ → a), since both letters came from one key | One letter at a time | The screen and the keys stay in step, so Escape gives back what was typed |
| Telex only, disabled with VNI, like Quick Telex. Quick Telex and Quick consonants work together (`ccag` → chang) | | VNI users type every letter |
| A word that used a quick consonant comes back as typed at word end when its keys are three or more letters and one of the 10,000 common English words (`dog`, `bag`, `ask`, `fish`, `cash`, `was`), even when the rendering is a real syllable; the consonant typed in full stays Vietnamese (`bang`, `quas` → quá). Two keys stay the shortcut's word (`ah` → anh, `fa` → pha, `we` → que). The Vietnamese words the rule costs are listed in known_limitations.tsv with their full spelling (`fee` for phê → `phee`, `way` → `quay`, `was` → `quas`, `ash` → `anhs`). Other English words come back by the existing rules when they make a non-word (`big`, `oh`, `with`, `fine`); a rarer one that makes a real syllable stays Vietnamese (`jam` → giam, `hag` → hang, `bug` → bung): known_limitations.tsv, and Escape restores and learns it | Vietnamese always wins (the first build) | The user chose "English wins" (2026-12-06) after round 1 found common words turned Vietnamese (`dog` → dong, `ask` → ách); only the shortcut gives way, never the full spelling. Round 2 found it cost `ah` → anh, the shortcut's commonest word, and the user chose "Keep 2-letter shortcuts" (2026-12-06) |
| An end key closes only after a vowel of the rhyme, not after the u of qu or the i of gi (`wh` → quh, `jg` → gig) | | Those letters belong to the initial; `what` would show quhnat while typed |
| Off by default. Settings → Typing → Input method gets the toggle "Quick consonants" ("Phụ âm nhanh") under Quick Telex. The footer names both: "Quick Telex: cc → ch, gg → gi, kk → kh, nn → ng, pp → ph, qq → qu, tt → th. Quick consonants: at the start of a word f → ph, j → gi, w → qu; at the end g → ng, h → nh, k → ch. Telex only." Stored as `rustkey.quickConsonants`; the engine gets it through `vietkey_set_quick_consonants`. `AppState.quickTelexAvailable` becomes `telexOptionsAvailable` and greys out both | | One footer for the section, as the others have |
| `Engine::set_quick_consonants(on)`; `Word::press` takes the two Quick settings together; the CLI's `--quick` turns both on | A second CLI flag | The CLI is for trying things by hand |

## Acceptance criteria

- **AC-001** Given Quick consonants on, when a word starts with `f`, `j` or `w`, then it shows ph, gi, qu (`fa` → pha, `fas` → phá, `jaf` → già, `wa` → qua, `wys` → quý, `Fa` → Pha), and the same key again undoes it (`ff` → f, `jj` → j, `ww` → w, `ffa` → fa), taking a tone that only the pair's vowel carried (`jfja` → ja, `wswa` → wa).
- **AC-002** Given Quick consonants on, when `g`, `h` or `k` follows a vowel, then it shows ng, nh, ch (`ag` → ang, `ah` → anh, `ak` → ach, `sakj` → sạch, `tieegs` → tiếng, `AG` → ANG), the same key again undoes it (`agg` → ag, `akk` → ak), Backspace removes the pair at once (with its tone: `jf` ⌫ and `jfj` ⌫ leave nothing) and Escape gives back the keys typed; `ng`, `nh`, `ch` typed in full are unchanged (`ang`, `anh`, `ach`), and no end pair follows the u of qu or the i of gi (`wh` → quh, `jg` → gig).
- **AC-003** Given Quick consonants on, when the word ends, then an English word comes back as typed (`big`, `oh`, `with`, `fine`), so does a common English word of three letters or more that used a quick consonant (`dog`, `bag`, `ask`, `fish`, `cash`, `was`, `Dog`) while two keys stay Vietnamese (`ah` → anh, `fa` → pha, `we` → que), and an undone pair ends as the keys typed (`ww`, `agg`); a Vietnamese word ends as shown (`fas` → phá, `sakj` → sạch, `hoag` → hoang), and so does one typed in full (`bang`, `quas` → quá); with Quick Telex on too, both apply (`ccag` → chang).
- **AC-004** Given Quick consonants off (the default), or VNI, then nothing changes (`fa` → fa, `ag` → ag).
- **AC-005** Given the C API, then Quick consonants is off after `vietkey_init`, and `vietkey_set_quick_consonants(1)` turns it on for every following word and `0` off.
- **AC-006** Given Settings, then "Quick consonants" is off by default, a change persists across launches and reaches the engine at launch, and both Quick toggles are unavailable while VNI is chosen.
- **AC-007** Given Settings → Typing, then the toggle and the footer show in English and Vietnamese and the pane fits without scrolling.
- **AC-008** Given keys typed with Quick consonants on, then the key latency stays within its budget.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/quick_consonants.rs › ac_001_a_start_key_types_its_consonant (rows AC-001 of quick_consonants_cases.tsv) | `cargo test --manifest-path rust/engine/Cargo.toml --test quick_consonants ac_001` |
| AC-002 | rust/engine/tests/quick_consonants.rs › ac_002_an_end_key_types_its_consonant, ac_002_backspace_and_escape (rows AC-002) | `cargo test --manifest-path rust/engine/Cargo.toml --test quick_consonants ac_002` |
| AC-003 | rust/engine/tests/quick_consonants.rs › ac_003_word_ends (rows AC-003) | `cargo test --manifest-path rust/engine/Cargo.toml --test quick_consonants ac_003` |
| AC-004 | rust/engine/tests/quick_consonants.rs › ac_004_off_and_vni_are_unchanged (rows AC-004) | `cargo test --manifest-path rust/engine/Cargo.toml --test quick_consonants ac_004` |
| AC-005 | rust/ffi/tests/quick_telex.rs › ac_005_quick_consonants_reach_every_word | `cargo test --manifest-path rust/ffi/Cargo.toml --test quick_telex ac_005` |
| AC-006 | macos/Tests/InputMethodTests.swift › quickConsonantsAreChosenAndRemembered | `scripts/test-shell.sh` |
| AC-007 | manual | The Typing pane rendered in en and vi and checked by eye; copy covered by `scripts/test-localization.sh`, fit by `SettingsWindowTests` |
| AC-008 | rust/engine/tests/performance.rs › quick_consonants_stay_within_budget | `cargo test --manifest-path rust/engine/Cargo.toml --release --test performance quick_consonants` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (## Quick Telex section, Settings line), CHANGELOG, design-system.md (Typing tab, fixed term Phụ âm nhanh), known_limitations.tsv, todo; no privacy claim changed
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type --quick`: fas → phá, jaf → già, wys → quý, sakj → sạch, tieegs → tiếng, ah → anh, fa → pha, we → que, ja → gia, ccag → chang; dog, bag, ask, fish, was, big, with, fine, what, when, risk as typed; bang, quas → quá, anhs → ánh; jam → giam; the Typing pane rendered in en and vi

## Must never break

- With both Quick settings off, every existing corpus row types as before.
- Quick Telex rows still pass with Quick consonants on.
- VNI typing is unchanged; typed text is never logged or stored.

## Out of scope

- Separate settings for the start and the end consonants.
- All-capital words after a start pair (`FA` shows PhA).

## Review

**What fired:** Code (engine, C API, Swift setting) and UI (a toggle in `macos/Sources/App`). Security didn't fire: risk is low, with no untrusted input reaching a shell, a path or a database, and no typed text stored.

**Round 1.** `sdlc:ui-reviewer` PASS; `sdlc:code-reviewer` FAIL.
- Code H1, fixed: undoing a start pair kept its tone (`jfja` showed jà, and `jfj` ⌫ left an `f` in the keys). `Word::drop_stranded_tone` clears it and gives its keys to the remaining letter so Backspace removes them; Quick Telex's undo uses it too, fixing the same gap there (`ggfg` ⌫).
- Code H2, decided by the user: many common English words turned Vietnamese (`dog` → dong, `ask` → ách, `fish` → phính, `we` → que). The user chose "English wins" (2026-12-06): a word that used a quick consonant and whose keys are a common English word comes back as typed; the full spelling stays Vietnamese.
- Code L1, fixed: rows `ww`, `agg` at word end. Code L2, fixed: no end pair after the u of qu or the i of gi (`what` no longer shows quhn… while typed).
- Code F1, fixed: the FFI field comment.
- UI M1, fixed: the footer reads "at the start of a word f → ph, j → gi, w → qu; at the end g → ng, h → nh, k → ch" in English and Vietnamese.
- UI L1 (the VNI state seen only in code) and L2 (a three-line footer that still fits), accepted.

**Round 2.** `sdlc:code-reviewer` FAIL. Every round-1 fix confirmed; keyless letters only come from a quick consonant, so `has_quick_consonant` is exact, and the restore branch sits after learned words, abbreviations and the English list.
- H1, decided by the user at the review cap: "English wins" cost the shortcut's own words (`ah` → anh, `fa` → pha). The user chose "Keep 2-letter shortcuts" (2026-12-06): English wins only for three keys or more. The words it still costs (`fee` phê, `way` quay, `was` quá, `ash` ánh) and `we` → que are in known_limitations.tsv with their full spellings.
- F1, fixed: the 10k list's comment names its new use.
- No third round: the change after round 2 is a length check and corpus rows, covered by verify and the full suites.

**Drift:** in Deviations: the Quick Telex test file's lock and its undo fix; the corpus rows from each round; the unit-test calls in auto_restore.rs; the limitations rows.

**Lessons filed:** none new.
