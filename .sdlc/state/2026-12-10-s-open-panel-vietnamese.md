# 2026-12-10-s-open-panel-vietnamese
Status: done
Process: 3
Track: S   (footprint: 2 files)
Risk: low
Top model: opus
Base: b066409
Owner: tammai.it@gmail.com
Tool: claude-code
Current: Stage 4 – Ship

## Tasks
1. **Send the text to an open or save panel's own process** — AC-001, AC-002
   - Files: `macos/Sources/Input/KeyProcessor.swift`, `macos/Tests/KeyProcessorTests.swift`
2. **Keep the last answer only while the same app is frontmost** — AC-003, AC-004
   - Files: `macos/Sources/Input/KeyProcessor.swift`, `macos/Tests/KeyProcessorTests.swift`
3. **Keep which panel has the keys from its notifications** — AC-005, AC-006
   - Files: `macos/Sources/Input/KeyProcessor.swift`, `macos/Tests/KeyProcessorTests.swift`

## Public Surface
- none

## Gate log
- 2026-12-10 Stage 1: pass
- 2026-12-10 Stage 2: pass — no review: low risk, no public surface; `scripts/test-shell.sh` passed in one run
- 2026-12-10 Measure: `KeyFocus.target` p50 0.19 ms, p99 0.22 ms with two panel processes running; idle footprint 14,746,440 B, the same as 0.5.3
- 2026-12-10 Optimize: panels kept from notifications; `KeyFocus.target` about 0.1 µs with no panel of the frontmost app; idle footprint 14,975,816 B, peak 15,614,792 B (14.89 MiB)

## Deviations
- 2026-12-10 test-change macos/Tests/KeyProcessorTests.swift What: `KeyFocus(focusedPid:)` becomes `KeyFocus(lookup:)` in the existing cases. Why: the lookup now tells a failed answer from no answer. Effect: none on what the cases check.
