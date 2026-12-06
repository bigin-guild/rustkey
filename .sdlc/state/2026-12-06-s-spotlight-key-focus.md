# 2026-12-06-s-spotlight-key-focus
Status: done
Process: 3
Track: S   (footprint: 3 files)
Risk: low
Top model: opus
Base: 6e60b1c
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 6e60b1c tree 3b2cbb8e8ecbaeb5c97751030b0264b63a4bf032
Current: Stage 4 – Ship

## Tasks
1. **Post replaced text to the app with the keyboard** — AC-001 AC-002 AC-003
   - Files: `macos/Sources/Input/KeyProcessor.swift`, `macos/Tests/KeyProcessorTests.swift`

## Public Surface
- none

## Gate log
- 2026-12-06 Stage 1: pass
- 2026-12-06 Stage 2: pass — UI review PASS; one low fixed

## Deviations
- 2026-12-06 macos/Sources/Input/InjectionStrategy.swift macos/Tests/InjectionStrategyTests.swift What: Spotlight maps to select-and-retype (AC-004), and a lookup that can't complete keeps the last answer. Why: the hand check showed Spotlight's inline suggestion takes a backspace (vviệt) and the lookup fails while Spotlight is busy. Effect: two more files; still one cause area

## Open questions
-
