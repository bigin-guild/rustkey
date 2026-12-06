# 2026-12-06-s-abbreviation-line-break
Status: done
Process: 3
Track: S   (footprint: 5 files)
Risk: low
Top model: opus
Base: 635e15f
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 635e15f tree 49265bca510a3f3df849807dbd342022eb048eea
Current: Stage 4 – Ship

## Tasks
1. **Name the line break when an expansion with one is refused** — AC-001 AC-002
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/AbbreviationsTests.swift`, `macos/Tests/LocalizationTests.swift`

## Public Surface
- none

## Gate log
- 2026-12-06 Stage 1: pass
- 2026-12-06 Stage 2: pass — UI review passed

## Deviations
- 2026-12-06 test-change macos/Tests/AbbreviationsTests.swift What: the U+2028 case becomes a lone \r. Why: only entries already refused get the new message, so a backup whose expansion holds U+2028 still restores; U+2028 was never refused. Effect: AC-001 names \n, \r\n and \r; nothing refused changes.

## Open questions
-
