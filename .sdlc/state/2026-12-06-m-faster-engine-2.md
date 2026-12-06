# 2026-12-06-m-faster-engine-2
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-m-faster-engine-2.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 6 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: 667b68b
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 667b68b tree 9708e3cbc9f8778aaab7c016117ffb53a3ccb2f4
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Letter::keys ops used: push, is_empty, len, [0], contains, iter_mut, drain(1..), append, extend, mem::take (telex.rs, telex/vni.rs)
- Engine resets the word with telex::Word::new() in press/Escape, reset and end_word (buffer.rs)

## Tasks
1. **Inline key list for Letter, and vowel-group matching without Strings** — AC-001 AC-002 AC-003
   - Files: `rust/engine/src/telex.rs`, `rust/engine/src/telex/vni.rs`
2. **Render into the reused buffer and keep the word's buffers across words** — AC-001 AC-002 AC-003
   - Files: `rust/engine/src/telex.rs`, `rust/engine/src/buffer.rs`
3. **Speed bound and allocation test** — AC-001 AC-002 AC-003
   - Files: `rust/bench/tests/engine_speed.rs`, `rust/bench/tests/engine_allocs.rs`
4. **Record and todo** — AC-001
   - Files: `docs/sdlc/todo.md`, `CHANGELOG.md`

## Public Surface
- none

## Test lock
- `rust/bench/tests/engine_allocs.rs` sha256:de5afa18168a68c4f337016d08db14ab96ad2fdea40d692fdf39a29872638d77
- `rust/bench/tests/engine_speed.rs` sha256:bd042630a1dd4c0fd69742652dd2f1603a3586691d6d422408e869180ac33322

## Gate log
- 2026-12-06 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-06 review: ran code (diff over 5 files), not asked: low risk
- 2026-12-06 Stage 3: pass

## Deviations
- 2026-12-06 test-change rust/bench/tests/engine_allocs.rs What: only letter keys are counted; a comma or period inside a corpus word is typed but not counted. Why: punctuation ends the word, and word-end allocation is out of scope; the first build showed every remaining allocation was on a word-ending , or . Effect: AC-003 tests letter keys, as it says.
- 2026-12-06 test-change rust/bench/tests/engine_allocs.rs What: the module comment is rewrapped and says punctuation isn't counted. Why: it ran past the line width after the previous change. Effect: none on AC-003.
- 2026-12-06 rust/engine/src/tone.rs What: tone_index walks the vowels with an iterator instead of collecting them into a Vec. Why: placing the tone allocated on every key of a word with a tone, which AC-003 forbids; the plan missed it. Effect: same answers (the engine corpora pass); task 1 also covers this file.
- 2026-12-06 test-change rust/bench/tests/engine_allocs.rs What: a second test, a word after Escape and a tone after a stranded one (quick consonants on); the tests share a lock; the failure list is sorted before dedup. Why: code review round 1 found both cases still allocated (raw and tone_keys lost their buffers to mem::take), and dedup only merged neighbours. Effect: AC-003 covers both cases.
- 2026-12-06 rust/engine/src/telex.rs What: unit tests for Keys and for a cleared long word giving its memory back; Word::clear shrinks letters past 64. Why: code review round 1 (a long word kept its memory for the app's life). Effect: no AC change; must-never-break holds.

## Open questions
-
