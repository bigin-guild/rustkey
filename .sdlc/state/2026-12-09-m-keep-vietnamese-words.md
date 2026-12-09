# 2026-12-09-m-keep-vietnamese-words
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-09-m-keep-vietnamese-words.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 13 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-09
Base: 1d567b0
Owner: tam.mai@bigin.vn
Tool: claude-code
Verified: 1d567b0 tree 63d098b268514eff5aeb5007b36792af02ffad2e
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- restore decision: finish_word in rust/ffi/src/lib.rs:631 (learned keys first, then Engine::end_word_with)
- the header macos/Sources/Bridge/vietkey.h is hand-written, not cbindgen output
- the user chose: one list (Learned Words), a Keep as button, no change to the built-in syllable list

## Tasks
1. **Learned words with marks keep the rendering; vietkey_render_keys** — AC-001 AC-002 AC-003 AC-004
   - Files: `rust/ffi/src/lib.rs`, `macos/Sources/Bridge/vietkey.h`, `rust/ffi/tests/learned_marked.rs`
2. **Store accepts marked words in NFC; Keep as button and copy** — AC-005 AC-006 AC-007
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/App/SettingsView.swift`, `macos/Resources/en.lproj/Localizable.strings`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/LearnedWordsTests.swift`, `macos/Tests/LocalizationTests.swift`, `scripts/test-learned-words.sh`
3. **Docs** — AC-008
   - Files: `README.md`, `CHANGELOG.md`, `docs/sdlc/design-system.md`

## Public Surface
- export `vietkey_render_keys` — AC-004

## Test lock
- `macos/Tests/LearnedWordsTests.swift` sha256:be6a72928eba1f0f94aabafa692a8edbb5d596fad2b58d798407761d07b2d55d
- `macos/Tests/LocalizationTests.swift` sha256:ed165373269e93230398507f7f0f5399d669002cb2a1990e1baa9bf1fa024403
- `rust/ffi/tests/learned_marked.rs` sha256:211175f578aaa8cf4ff42302ffbe09403ab4a3fb40fe6cd8874145e6476ca069

## Gate log
- 2026-12-09 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-09 Stage 2: pass
- 2026-12-09 review: ran code, ui (Public Surface not none; diff touches areas.ui macos/Sources/**), not asked: low risk
- 2026-12-09 Stage 3: fail — round 1: UI-1/CR-1, CR-5 high; CR-2, CR-3, CR-4, UI-2, UI-3, UI-4 fixed now; UI-5, UI-6, UI-7 tickets
- 2026-12-09 make test-shell: every suite passes but package (Developer ID signing): this Mac has no Developer ID Application identity; scripts/package.sh untouched
- 2026-12-09 Stage 2: pass — round 1 fixes: CR-1..5, UI-1..4; verify PASS
- 2026-12-09 Stage 3: fail — round 2: CR-6 high (user granted one more round); UI-8 medium, UI-9..11 lows fixed now; CR-7, CR-8 tickets
- 2026-12-09 Stage 2: pass — round 2 fixes: CR-6, UI-8..11; verify PASS
- 2026-12-09 Stage 3: pass — round 3 PASS; CR-9 medium (Return after word end) and CR-11 fixed now, closed by verify; CR-10 ticket
- 2026-12-09 Stage 2: pass — CR-9, CR-11 fixed; verify PASS
- 2026-12-09 Stage 3: pass — code r3 PASS, ui r2 PASS; round-3 mediums fixed, verify PASS

## Deviations
- 2026-12-09 test-change macos/Tests/LearnedWordsTests.swift What: Add refuses words with marks again; Keep as takes a shown or pasted marked word (decomposed too); adds the latest-choice-wins case Why: review round 1 CR-1/UI-1, CR-5, CR-2
- 2026-12-09 test-change macos/Tests/LocalizationTests.swift What: the old 'without marks' refusal is back for Add, the caption is reworded, Keep as refusals by reason Why: review round 1 CR-5, UI-1, UI-3
- 2026-12-09 AC-005 AC-007 What: Add keeps refusing a word with marks; Keep as takes a word that already has marks (typed in Rustkey's own field, or pasted) Why: review round 1 CR-5 (typing rows in the field shows rớ, and Add learned rớ silently) and UI-1 Effect: pasting a marked word works through Keep as, not Add
- 2026-12-09 rust/ffi/tests/learned_marked_review.rs What: new test file for the tone-style and shortcut cases (AC-002) Why: review round 1 CR-3, CR-4
- 2026-12-09 task 2 scripts/test-learned-words.sh What: dropped; AC-005 and AC-006 run the swiftc command inline Why: red --at runs at Base, where the new script doesn't exist Effect: none on scope
- 2026-12-09 test-change macos/Tests/LearnedWordsTests.swift What: adds Keep as on a shown ể after learning eer (and rows stays) Why: review round 2 CR-6
- 2026-12-09 test-change macos/Tests/LocalizationTests.swift What: Add's refusal for a marked word points to Keep as; the Vietnamese caption quotes the button names Why: UI review round 2 UI-8, UI-11
- 2026-12-09 test-change macos/Tests/LearnedWordsTests.swift What: adds the Return routing cases (eer after ể was shown keeps ể; rows and a never-shown eer add) Why: review round 3 CR-9
- 2026-12-09 test-change macos/Tests/LocalizationTests.swift What: the Vietnamese Add refusal quotes the button names Why: review round 3 CR-11

## Open questions
-
