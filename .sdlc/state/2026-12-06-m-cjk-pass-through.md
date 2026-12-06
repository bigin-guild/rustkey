# 2026-12-06-m-cjk-pass-through
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-06-m-cjk-pass-through.md   (this feature's record for people)
Track: M   (sized up because: Swift shell: key path, menu notice, strings, tests; no engine change; footprint: 10 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-06
Base: cef9b8b
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: cef9b8b tree 9e23b0aa1b6d2665f2f32692c9900b4dafae4d6e
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
Classifier and system read in KeyLayout.swift; KeyProcessor passes through; InputMethodNotice in MenuContent; MenuBar item; en/vi strings; docs

## Handoff
-

## Tasks
1. **Classify input sources** — AC-001 AC-002
   - Files: `macos/Sources/Input/KeyLayout.swift`, `macos/Tests/KeyLayoutTests.swift`
2. **Pass keys through** — AC-003 AC-005
   - Files: `macos/Sources/Input/KeyProcessor.swift`
3. **Menu notice** — AC-004
   - Files: `macos/Sources/App/MenuContent.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Resources`, `macos/Tests/MenuTests.swift`, `macos/Tests/LocalizationTests.swift`

## Public Surface
- none

## Test lock
- `macos/Tests/KeyLayoutTests.swift` sha256:3080d80ad52ed6e861aac26a6aee2fbc9609ea5a652b3a3a5b83ed3cb0aeff29
- `macos/Tests/KeyProcessorTests.swift` sha256:787a78b33dffbc57ccd3ef226f5a181c61fabae10501cbf3ce8dda0ac1fea1fe
- `macos/Tests/MenuTests.swift` sha256:69ef899e2520d4f28b042917a0e57bed188d2c4ddf493b9ef13d1aeaa188c60d

## Gate log
- 2026-12-06 AC-005 latency: TISCopyCurrentKeyboardInputSource plus the cached compare costs 1.3-2.8 us per key on this Mac (20,000 reads, -O), against the 1 ms budget; the classification is cached per source
- 2026-12-06 AC-003 by hand, inconclusive: on ABC, HID-posted keys through the branch build typed vieejt -> việt in TextEdit. Selecting Pinyin from a command-line process (TISSelectInputSource, then Control+Space) changed the reported source, but TextEdit never composed (macOS's indicator stayed on ABC), so the pass-through could not be watched. Pinyin disabled and ABC restored afterwards. The switch logic is covered by switchingInputSourcesIsNoticed; the user is asked to try Pinyin by hand before merge.

## Deviations
- 2026-12-06 scope macos/Resources/vi.lproj/Localizable.strings What: the notice's two Vietnamese strings. Why: the plan named the macos/Resources folder, not the file. Effect: none beyond the planned copy.
- 2026-12-06 scope .impeccable/config.json What: an untracked file from the user's design tool, present before this change. Why: it is not this change's and is not committed. Effect: none; left out of the commit.
- 2026-12-06 test-change macos/Tests/KeyLayoutTests.swift What: adds switchingInputSourcesIsNoticed and inputMethodCheckStaysWithinTheBudget; no existing assertion changes. Why: code review M1, the source switch and the per-key cost were untested. Effect: AC-003's switch and AC-005's budget become tests.
- 2026-12-06 test-change macos/Tests/MenuTests.swift What: the expected hint is now 'Keys pass through. Switch to ABC to type Vietnamese.' Why: UI review M2, the hint was the menu's longest line. Effect: AC-004's copy is shorter.
- 2026-12-06 test-change macos/Tests/LocalizationTests.swift What: the expected Vietnamese hint drops 'một bàn phím như'. Why: UI review M1 and M2, 'bàn phím' named the Keyboard pane and the line was long. Effect: AC-004's vi copy is shorter.
- 2026-12-06 scope macos/Tests/KeyProcessorTests.swift scripts/test-shell.sh macos/Sources/Input/KeyProcessor.swift What: a new KeyProcessor test, built by test-shell.sh, and KeyProcessor taking its input-method reader. Why: review cap, the user chose 'Add the test, then ship'; round 2 H1 found the key path untested. Effect: AC-003's pass-through, word reset and resume are tested without injecting keys.
- 2026-12-06 test-change macos/Tests/KeyProcessorTests.swift What: the resume check reads the second e (ee gives ê) instead of the t after it. Why: the t only appends, so its result carries no ê; the check read the wrong key. Effect: none on what AC-003 asserts.

## Open questions
-
