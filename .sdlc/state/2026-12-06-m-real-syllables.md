# 2026-12-06-m-real-syllables
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-m-real-syllables.md   (this feature's record for people)
Track: M   (sized up because: engine auto-restore, a new data file and its generator, attribution, tests, docs; footprint: 8 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: c29430a
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: c29430a tree 36ea66542f7d019eed8720603bdceb6ae9294f2f
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- is_valid_word (auto_restore.rs) gains a lookup of letters-with-marks + tone digit in an embedded sorted list (vietnamese_syllables.txt, from Viet74K via scripts/gen-syllables.py); load it in load_dictionary. Letter::marked gives the vowel-marked char without tone; Tone variants map Sac 1, Huyen 2, Hoi 3, Nga 4, Nang 5. Watch the corpora: any Vietnamese word whose syllable is missing will now restore.

## Tasks
1. **Syllable data** — AC-004
   - Files: `rust/engine/data/vietnamese_syllables.txt`, `scripts/gen-syllables.py`, `ATTRIBUTION.md`
2. **Real-syllable check** — AC-001 AC-002 AC-003 AC-005
   - Files: `rust/engine/src/auto_restore.rs`, `rust/engine/tests/corpus/auto_restore.tsv`
3. **Docs** — AC-001
   - Files: `README.md`, `CHANGELOG.md`, `docs/sdlc/todo.md`

## Public Surface
- none

## Test lock
- `rust/engine/src/auto_restore.rs` sha256:3bfdfc907787fa8f96d8eb06090a7a70737edbb7a2dd31e2fedb15bb9dfd06de
- `rust/engine/tests/auto_restore_corpus.rs` sha256:30ea27e1ea21e8bcec952a72efdccc7ce052f0bb8d61618f1b719f0a5db8a97e

## Gate log
- (oldest first: each new line goes at the bottom of this list)

## Deviations
- 2026-12-06 scope rust/engine/tests/vni_corpus.rs What: a SYL-001 test running the new VNI rows. Why: AC-001 covers VNI. Effect: one more corpus test
- 2026-12-06 test-change rust/ffi/src/lib.rs What: ending_a_word_drops_the_result_text types vieetj (việt) instead of vieej (việ). Why: việ is no real syllable, so Space now restores it and writes text. Effect: the test still checks the ended word's text is dropped
- 2026-12-06 test-change rust/ffi/tests/ffi.rs What: ac_005 types việt instead of việ; the learned-word tests use rows (rớ) instead of sees (sế). Why: việ and sế are no real syllables and now restore without learning. Effect: the same behaviours, on real syllables
- 2026-12-06 test-change rust/ffi/tests/layouts.rs What: the digit-ends-the-word case types vieejt (việt) instead of vieej. Why: việ now restores at the digit. Effect: the same check on a real syllable
- 2026-12-06 test-change rust/engine/tests/corpus/stroke_cases.tsv What: the late-d row is dieemrd → điểm instead of dieemd → điêm. Why: điêm is no real syllable and now restores at word end. Effect: the late stroke is checked on a real word
- 2026-12-06 test-change macos/Tests/LearnedWordsTests.swift What: rows (rớ) instead of sees (sế). Why: sế is no real syllable, so it restores without learning. Effect: learning is still tested
- 2026-12-06 scope scripts/test-notices.sh What: checks ATTRIBUTION.md names vietnamese_syllables.txt. Why: the GPL notice must travel with the data. Effect: the notices test covers the new file
- 2026-12-06 scope rust/engine/tests/performance.rs What: word_ends_stay_within_budget. Why: AC-005, the lookup runs at word end, which the other timing tests barely exercise. Effect: prints ms per key
- 2026-12-06 test-change rust/engine/src/auto_restore.rs What: the file holds the code and its unit tests; the code gained the syllable lookup after the red run. Why: the test lock hashes the whole file. Effect: none on the tests themselves
- 2026-12-06 scope rust/engine/tests/corpus/auto_restore_cases.tsv What: SYL-001 rows (more, mores, việt, hòa, rơ). Why: AC-001's corpus proof. Effect: new rows only
- 2026-12-06 scope rust/engine/tests/corpus/vni_cases.tsv What: SYL-001 rows (moe3, ho2a). Why: AC-001 for VNI. Effect: new rows only
- 2026-12-06 scope scripts/gen-syllables.py main What: the generator's entry point (main) and its key function, plus an EXTRA list (nguyễn, đắk, lắk) and the i/y alternate spelling. Why: Viet74K lacks some name syllables and often has one of kĩ/kỹ. Effect: 8,905 syllables; every corpus word and common name syllable is covered
- 2026-12-06 scope scripts/gen-syllables.py What: EXTRA is only nguyễn; đắk and lắk are gone. Why: a final k fails the spelling rules before the list is consulted, so they never helped. Effect: 8,903 syllables
- 2026-12-06 test-change rust/engine/src/auto_restore.rs What: real_syllables tests is_real_syllable (adds ừm, ờm; asserts no chy, try, gy, nhỳ); is_valid_word is back to the spelling rules. Why: review round 1 H1 and the user's 'Only English keys' rule. Effect: AC-003 as rewritten
- 2026-12-06 test-change rust/engine/tests/vni_corpus.rs What: the SYL-001 test is syl_001_vni_keeps_its_rendering, after the last test; the VNI row moe3 expects mỏe. Why: VNI keys are never English, so VNI keeps its rendering; F1 moved it off another test's comment. Effect: AC-001's VNI part
- 2026-12-06 test-change rust/engine/tests/corpus/auto_restore_cases.tsv What: rows uwmf → ừm, owmf → ờm, moer → mỏe. Why: non-English keys keep their rendering (H1). Effect: AC-001
- 2026-12-06 scope rust/engine/src/buffer.rs What: a Telex word-end branch restores an English word whose rendering is no listed syllable. Why: the user's 'Only English keys' rule after review round 1. Effect: is_valid_word is unchanged; the FFI, layouts and stroke test edits are reverted, since việ and điêm are no English keys
- 2026-12-06 test-change rust/engine/tests/corpus/auto_restore_cases.tsv What: rows More → More, er → ẻ, emr → ẻm. Why: review round 2 L5 and M1 (a probe of all 97,592 dictionary words found 757 renderings the rule now restores; ẻ, ẻm and kô were the real words among them and went into EXTRA). Effect: AC-001
- 2026-12-06 test-change rust/engine/tests/corpus/known_limitations.tsv What: the row is rows → rớ instead of sees → sế. Why: review round 2 L4; sees now restores on its own. Effect: the remaining limitation of this kind is listed

## Open questions
-
