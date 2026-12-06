# 2026-12-06-m-quick-consonants
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-m-quick-consonants.md   (this feature's record for people)
Track: M   (sized up because: engine option beside Quick Telex, C API setter, a Settings toggle and tests: about 15 files, approach clear; footprint: 15 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: b5f3187
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: b5f3187 tree 716028e77940e5e16eff99e65eb4bc00061dbf27
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
test-first: engine corpus, FFI test, Swift setting test, timing test; then Word::press start/end pairs, Backspace of a pair, the setter, the toggle

## Handoff
-

## Tasks
1. **Engine pairs** — AC-001 AC-002 AC-003 AC-004 AC-008
   - Files: `rust/engine/src/telex.rs`, `rust/engine/src/buffer.rs`, `rust/engine/src/bin/rustkey.rs`, `rust/engine/tests/quick_consonants.rs`, `rust/engine/tests/corpus/quick_consonants_cases.tsv`, `rust/engine/tests/performance.rs`
2. **C API** — AC-005
   - Files: `rust/ffi/src/lib.rs`, `macos/Sources/Bridge/vietkey.h`, `rust/ffi/tests/quick_telex.rs`
3. **Setting** — AC-006 AC-007
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/InputMethodTests.swift`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/InputMethodTests.swift` sha256:759755951d43f47452cb945415bc10da443fe70b2fdfd50bec12745916a3d1ac
- `rust/engine/tests/performance.rs` sha256:db677e6a7425117a9722613afb4dee00e4676b4ebc83292a3a2b88a9eaf69728
- `rust/engine/tests/quick_consonants.rs` sha256:4831b19f764c692eb99d4f4863f27054f5b483c632bb78678e58c7bf4185aefb
- `rust/ffi/tests/quick_telex.rs` sha256:bfa25fd6c3e4de1a0d18b4476ae2bdcf2321d099788dcf68ac8528a1f8a309d9

## Gate log
- (oldest first: each new line goes at the bottom of this list)

## Deviations
- 2026-12-06 scope rust/engine/src/auto_restore.rs rust/engine/tests/corpus/known_limitations.tsv What: the unit-test calls to Word::press pass Quick::default(); we, way, fun, jam and hag listed as limitations with Quick consonants on. Why: Word::press takes both Quick settings together; trying the CLI showed common English words whose rendering is a real syllable stay Vietnamese. Effect: none on behaviour; the limitation is documented in the record, README and corpus.
- 2026-12-06 test-change rust/engine/tests/corpus/quick_consonants_cases.tsv What: rows jfja, wswa (stranded tone), wh, jg (no end pair after qu or gi), ww, agg at word end, and common English words that come back (dog, bag, ask, fish, cash, we, was, Dog) beside full spellings that stay Vietnamese (bang, quas, hoag). Why: code review round 1 H1, H2, L1, L2, and the user's choice English wins (2026-12-06). Effect: the corpus pins the new rule and the fixes.
- 2026-12-06 test-change rust/engine/tests/quick_consonants.rs What: Backspace after jf and after jfj leaves no raw keys. Why: code review round 1 H1: an undone pair kept its tone key. Effect: the screen and the keys stay in step.
- 2026-12-06 scope rust/engine/tests/quick_telex.rs What: Backspace after ggfg leaves no raw keys; Quick Telex's undo now shares drop_stranded_tone in telex.rs. Why: the same stranded-tone bug as H1, accepted as low in the Quick Telex review. Effect: Quick Telex's undo also keeps the screen and the keys in step.
- 2026-12-06 test-change rust/engine/tests/corpus/quick_consonants_cases.tsv What: we ends as que, not we; rows ah → anh and fa → pha at word end. Why: code review round 2 H1 found English wins cost ah → anh; at the review cap the user chose Keep 2-letter shortcuts (2026-12-06). Effect: English wins only for three keys or more; the lost words (fee, way, was, ash) are in known_limitations.tsv with their full spellings.

## Open questions
-
