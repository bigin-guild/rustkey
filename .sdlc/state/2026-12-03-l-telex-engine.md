# 2026-12-03-l-telex-engine
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-03-l-telex-engine.md   (this feature's record for people)
Track: L   (sized up because: several distinct parts (buffer, transforms, tone placement, CLI, corpus); footprint 11 files; footprint: 11 files)
Risk: low   (pure in-memory engine; no auth, payments, secrets, PII, migration, public-API breakage or untrusted input to a shell/path/db)
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-03
Base: 4d3219f
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 4d3219f tree fa04617e956db8882c1fa755f23c89a8d8035c33
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline

## Handoff
- Telex rules and examples: prd.md §5.2 (aa/aw/ee/oo/ow/uw/dd; tone keys s f r x j).
- Tone placement: old style marks the first vowel of oa/oe/uy (hòa, khỏe, thủy), new style the second; a vowel carrying a diacritic takes the tone.
- Corpus format: ac<TAB>style<TAB>keys<TAB>expected; each test filters its AC rows (rust/engine/tests/corpus/telex_cases.tsv).
- press(Space|Enter) returns an empty string and clears the buffer; the caller inserts the separator. Escape returns the raw keys.

## Tasks
1. **Engine API and word buffer** — AC-007 AC-008 AC-009
   - Files: `rust/engine/src/lib.rs`, `rust/engine/src/buffer.rs`
2. **Telex transforms and tone placement** — AC-001 AC-002 AC-003 AC-004 AC-005 AC-006
   - Files: `rust/engine/src/telex.rs`, `rust/engine/src/tone.rs`
3. **TSV corpus and per-AC harness** — AC-001 AC-002 AC-003 AC-004 AC-005 AC-006
   - Files: `rust/engine/tests/corpus/telex_cases.tsv`, `rust/engine/tests/telex_corpus.rs`
4. **Buffer, escape and backspace tests** — AC-007 AC-008 AC-009
   - Files: `rust/engine/tests/buffer.rs`
5. **CLI type command** — AC-010
   - Files: `rust/engine/src/bin/rustkey.rs`, `rust/engine/tests/cli.rs`
6. **Performance budget test** — none
   - Files: `rust/engine/tests/performance.rs`

## Public Surface
- export `Engine` — AC-001
- export `Key` — AC-007
- export `ToneStyle` — AC-006
- command `rustkey type <keys>` — AC-010

## Test lock
- `rust/engine/tests/buffer.rs` sha256:09d686ee6e1cc61f986ae963d79b5ca3e3e01fcff9eb9edb1ea1650753147cc8
- `rust/engine/tests/cli.rs` sha256:a67c18f7c608a1687c81323a23092cc2553ad1f2ad437a0b3ab950317b82dc5e
- `rust/engine/tests/corpus/telex_cases.tsv` sha256:fee74cd969004df8184b2bce44364e709ae8d7deab048b39e84aa4fab3004f86
- `rust/engine/tests/performance.rs` sha256:ec747f9a43c9f45c02cb74c4b0c9fe6f20a4dbec209240dfe0b547ee3253d58c
- `rust/engine/tests/robustness.rs` sha256:a8e5457d9637f6f74e25df29c890ad30f0f344beb8b1e7fd2258b6912461f1c8
- `rust/engine/tests/telex_corpus.rs` sha256:4d62bbace07e1b467ebc2a75dfb5f74113496a99a966f214aaf1a71adb7b47cb

## Gate log
- 2026-12-03 Stage 1: pass — plan self-approved (L): every AC maps to prd.md §5.2/§6.2/§11; no open questions; decisions settled by the spec and the setup answers; nothing beyond the roadmap's first phase
- 2026-12-03 review: ran code (public surface, L), self-chosen: L
- 2026-12-03 Stage 2: pass
- 2026-12-03 Stage 2: pass
- 2026-12-03 Stage 2: pass
- 2026-12-03 Stage 3: pass

## Deviations
- 2026-12-03 AC-005 corpus row What: changed the case from 'vietj' to 'vieetj' in AC-005 and tests/corpus/telex_cases.tsv. Why: 'vietj' renders 'viẹt' (plain e), so it did not prove the accented word; 'vieetj' still puts the tone after the final consonant and renders 'việt'. Effect: AC-005 proves the same behaviour with correctly transcribed keys.
- 2026-12-03 rust/engine/tests/robustness.rs What: added tests proving unknown characters pass through unchanged and a tone key before any vowel stays a letter. Why: review CR-M2 and CR-H4. Effect: no task named this new file; both behaviours are now covered.
- 2026-12-03 rust/engine/tests/corpus/known_limitations.tsv What: added the known-limitations list for English words that form Vietnamese syllables. Why: review CR-M4 and constitution § II. Effect: no task named this new file; unhandled English words are recorded, not silently dropped.
- 2026-12-03 scope cut round 2 What: deferred PRD §5.2's tone key typed before any vowel (msa -> msa, intended má). Why: holding a leading tone key until a vowel arrives would corrupt words whose first letter is a tone key (sach, star); telling them apart needs syllable validation. Effect: the engine keeps the key as a letter; the case is recorded in Decisions, Out of scope and known_limitations.tsv; AC-005 is unchanged.
- 2026-12-03 test-change rust/engine/tests/performance.rs What: timed the long-word phase on its own instead of averaging it into the 100k-word total. Why: review CR-M1; a long-word stall passed silently. Effect: the long phase now has its own under-1ms-per-key assertion; it holds no AC rows.
- 2026-12-03 test-change rust/engine/tests/corpus/telex_cases.tsv What: added the khuyur -> khuỷu row. Why: review CR-M3; the three-vowel tone branch had no corpus row. Effect: the branch is now covered by AC-003.

## Open questions
-
