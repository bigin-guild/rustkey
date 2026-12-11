# Telex switches ă and â, ơ and ô

## Why

**Request (verbatim):** "chứ ă/â, ô/ơ có thể thay thế nếu tiếp tục gõ dấu tương ứng, ví dụ: tắt thêm a có thể thành tất"

In Telex, a mark typed later replaces the other one on the same vowel, so a wrong mark is fixed without Backspace: `tawst` (tắt) then `a` gives `tất`, and `w` turns it back. VNI already does this with its digits (`ta8t6` → `tât`, `to7t6` → `tôt`).

**Proof (2026-12-11, `rustkey type`):** `tawsta` → `tawsta`, `taawst` → `taawst`, `towo` → `towo`, `coow` → `coow`. **Cause** (`rust/engine/src/telex.rs`): a repeated `a`/`o` reaches only a plain vowel group (`circumflex_target` matches `a`, not `ă`), and `w` reaches only `a`, `o`, `u` (`w_targets` has no `â` or `ô`), so the key becomes a letter and the word ends as the keys typed.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `a` turns a lone `ă` into `â`; `o` turns `ơ`/`ơi` into `ô`/`ôi`; `w` turns `â` into `ă` and `ô`/`ôi` into `ơ`/`ơi`, over a valid final like the existing reach-back | switching inside `ươ` and `oă` | the request names ă/â and ô/ơ; `ươ`/`uô` and `oă` are separate rules with their own collisions |
| Accepted: 11 of the 97,592 dictionary words now end as a Vietnamese reading (`caraway` → cẩy, `macaws` → mắc, `aways` → ấy, and names: `anwar`, `aswan`, `awa`, `gowon`, `haraway`, `marwan`, `rostow`, `towson`) | refusing the switch when the keys are English | measured on `english_100k.txt`: none of the 10,000 common words change; Escape restores these, and they go in `known_limitations.tsv` |

## Acceptance criteria

- **AC-001** In Telex, `a` after `ă` makes `â`: `tawsta` → `tất`, `tawta` → `tât`, `tawa` → `tâ`, `ddawngfa` → `đầng`, `Tawsta` → `Tất`.
- **AC-002** `w` after `â` makes `ă`: `taawst` and `taastw` → `tắt`, `laamw` → `lăm`.
- **AC-003** `o` after `ơ` makes `ô`: `towo` → `tô`, `towso` → `tố`, `cowio` → `côi`.
- **AC-004** `w` after `ô` makes `ơ`: `coow` → `cơ`, `cooiw` → `cơi`, `toostw` → `tớt`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/engine/tests/breve_circumflex_switch.rs › ac_001_a_turns_breve_into_circumflex | `cargo test --manifest-path rust/engine/Cargo.toml --test breve_circumflex_switch ac_001` |
| AC-002 | rust/engine/tests/breve_circumflex_switch.rs › ac_002_w_turns_circumflex_into_breve | `cargo test --manifest-path rust/engine/Cargo.toml --test breve_circumflex_switch ac_002` |
| AC-003 | rust/engine/tests/breve_circumflex_switch.rs › ac_003_o_turns_horn_into_circumflex | `cargo test --manifest-path rust/engine/Cargo.toml --test breve_circumflex_switch ac_003` |
| AC-004 | rust/engine/tests/breve_circumflex_switch.rs › ac_004_w_turns_circumflex_into_horn | `cargo test --manifest-path rust/engine/Cargo.toml --test breve_circumflex_switch ac_004` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (repeated vowels), CHANGELOG (Unreleased → Changed), known_limitations.tsv; no new data flow
- [x] The change's record links the PRD section it implements — prd.md § 5, linked below
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — `rustkey type 'tawsta taastw towo coow away'` → `tất tắt tô cơ away` (2026-12-11)

PRD: [§ 5 Engine Rust](../prd.md#5-engine-rust--thiết-kế-chi-tiết).

## Must never break

- English words end as before: `away`, `towel`, `coward`, `lower`, `power`, `awoken` (`breve_circumflex_switch.rs` › english_words_end_as_before, `KEEP` rows), and every existing corpus.
- `ww` and `aaa` still undo (`aww` → `aw`, `aaa` stays).
- VNI is unchanged.

## Out of scope

- Switching `ươ` ↔ `uô` and `oă` ↔ `oâ`.

## Review

No review ran: low risk, no trigger fired; every AC red then green (verify.py).
