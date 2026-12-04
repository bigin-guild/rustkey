# 2026-12-04-s-universal-build
Status: done
Process: 3
Track: S   (footprint: 4 files)
Risk: low
Top model: opus
Base: 81d54f6
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 81d54f6 tree 353a5a96f4fdfa4c370ad0d47ca7654d025ca9c0
Current: Stage 4 – Ship

## Tasks
1. **Universal build in build.sh** — AC-001, AC-002, AC-003
   - Files: `scripts/build.sh`
2. **Universal build test** — AC-001, AC-002
   - Files: `scripts/test-universal.sh`, `Makefile`
3. **Docs** — AC-001
   - Files: `README.md`

## Public Surface
- none

## Gate log
- 2026-12-04 Stage 1: pass
- 2026-12-04 Stage 2: pass — no review: no trigger fired

## Deviations
- 2026-12-04 scripts/test-shell.sh What: runs scripts/test-universal.sh after the signing tests. Why: make test-shell is the one command that runs every shell test, as it does for test-signing.sh. Effect: make test-shell takes about 40 s longer.

## Open questions
-
