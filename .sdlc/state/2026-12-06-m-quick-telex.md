# 2026-12-06-m-quick-telex
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-m-quick-telex.md   (this feature's record for people)
Track: M   (sized up because: engine option, C API setter, a Settings toggle and tests: about 14 files, approach clear; footprint: 14 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: e723949
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: e723949 tree deddf85751467c0f0b2d26e2710d5977fd6e3f5a
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
test-first: engine corpus, FFI test, Swift setting test, then Word::press quick pairs, the setter, the toggle

## Handoff
-

## Tasks
1. **Engine pairs** — AC-001 AC-002 AC-003
   - Files: `rust/engine/src/telex.rs`, `rust/engine/src/buffer.rs`, `rust/engine/src/bin/rustkey.rs`, `rust/engine/tests/quick_telex.rs`, `rust/engine/tests/corpus/quick_telex_cases.tsv`
2. **C API** — AC-004
   - Files: `rust/ffi/src/lib.rs`, `macos/Sources/Bridge/vietkey.h`, `rust/ffi/tests/quick_telex.rs`
3. **Setting** — AC-005 AC-006
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/InputMethodTests.swift`, `docs/sdlc/design-system.md`

## Public Surface
- none

## Test lock
- `macos/Tests/InputMethodTests.swift` sha256:b031246cf63cea4337d696007e1c8210f6723597a24c2034b56cc01ecabc8288
- `rust/engine/tests/performance.rs` sha256:813af7391666a9232c4e3b79f3307b14e6061d4a36b6eb2b1efc1942e2414134
- `rust/engine/tests/quick_telex.rs` sha256:34213baf4fd590edfd19cc2c0d586d353145d9fcb9bd0900b1248c7a08343c99
- `rust/ffi/tests/quick_telex.rs` sha256:c0764564beaec7ec83a85c6a58252449e10bf524fe649ce24eb83a625315fae8

## Gate log
- (oldest first: each new line goes at the bottom of this list)

## Deviations
- 2026-12-06 test-change rust/engine/tests/quick_telex.rs rust/engine/tests/corpus/quick_telex_cases.tsv rust/ffi/tests/quick_telex.rs What: AC-003 rows check the word as shown instead of after it ends; the C API test expects ccos, not ccó, at word end with the setting off; a row nng → ngg was added. Why: with Quick Telex off, ccos is no Vietnamese word, so the existing invalid-word rule already gives back the keys at word end (it did before this change); the rows had the wrong expectation. Effect: AC-003 checks that a doubled consonant stays two letters while typed, and AC-001 that a letter a pair made starts no pair.
- 2026-12-06 test-change rust/engine/tests/quick_telex.rs What: AC-003 rows check the word as shown instead of after it ends. Why: with Quick Telex off, ccos is no Vietnamese word, so the existing invalid-word rule gives back the keys at word end, as before this change. Effect: AC-003 checks that a doubled consonant stays two letters while typed.
- 2026-12-06 test-change rust/ffi/tests/quick_telex.rs What: with the setting off, ccos is expected to end as ccos, not ccó. Why: the invalid-word rule gives back the keys at word end, as before this change. Effect: the test checks the setting, not that rule.
- 2026-12-06 scope rust/engine/src/auto_restore.rs What: its two unit-test calls to Word::press pass false for the new quick argument. Why: Word::press takes the Quick Telex flag. Effect: none on behaviour.
- 2026-12-06 test-change rust/engine/tests/corpus/quick_telex_cases.tsv What: rows CCc → Cc, ggfga → gga (AC-001) and ccc, tttooi ending as typed (AC-002). Why: code review round 1 M1, L1, L2: the undo's case, its tone and its word end were untested. Effect: the third key's undo is pinned while typing and at word end.
- 2026-12-06 test-change macos/Tests/InputMethodTests.swift What: checks quickTelexAvailable is true with Telex and false with VNI. Why: code review round 1 H1: the disabled toggle was untested. Effect: AC-005's VNI clause has a test.
- 2026-12-06 scope rust/engine/tests/performance.rs rust/engine/tests/corpus/known_limitations.tsv What: a Quick Telex timing test; mann, conn, ann, dunn listed as limitations with Quick Telex on. Why: code review round 1 M2, M3 and the engine rules. Effect: AC-007 has a test (0.00045 ms per key); the nn words are documented.

## Open questions
-
