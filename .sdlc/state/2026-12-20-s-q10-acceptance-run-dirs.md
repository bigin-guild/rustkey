# 2026-12-20-s-q10-acceptance-run-dirs
Status: done
Process: 3
Track: S   (footprint: 19 files)
Risk: low
Top model: opus
Base: 5390151
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 5390151 tree d508d2b8e50cb8c454219deaa9d30dbace7e2368
Current: Stage 4 – Ship

## Tasks
1. **Guard test for Run output folders** — AC-001
   - Files: `scripts/test-acceptance-run-dirs.sh`
2. **Prefix mkdir -p to each Run cell writing into an unmade folder** — AC-001
   - Files: `docs/sdlc/changes/2026-12-04-m-keyboard-layouts.md`, `docs/sdlc/changes/2026-12-04-m-license-notices.md`, `docs/sdlc/changes/2026-12-04-m-single-instance.md`, `docs/sdlc/changes/2026-12-05-m-custom-shortcut.md`, `docs/sdlc/changes/2026-12-06-s-click-ends-word.md`, `docs/sdlc/changes/2026-12-06-s-spotlight-key-focus.md`, `docs/sdlc/changes/2026-12-10-m-one-click-update.md`, `docs/sdlc/changes/2026-12-10-m-typing-blocked-mark.md`, `docs/sdlc/changes/2026-12-11-m-idle-wakeups.md`, `docs/sdlc/changes/2026-12-11-m-input-source-button.md`, `docs/sdlc/changes/2026-12-11-m-one-update-button.md`, `docs/sdlc/changes/2026-12-11-m-remove-sentence-capitals.md`, `docs/sdlc/changes/2026-12-11-s-abbreviation-beep.md`, `docs/sdlc/changes/2026-12-11-s-abbreviation-refusal-beeps.md`, `docs/sdlc/changes/2026-12-11-s-brew-update-no-prompt.md`, `docs/sdlc/changes/2026-12-13-m-webkit-app-typing.md`, `docs/sdlc/changes/2026-12-18-m-unbundled-webkit-typing.md`, `docs/sdlc/changes/2026-12-20-s-q4-brew-failure-line.md`

## Public Surface
- none

## Gate log
- 2026-12-20 Stage 1: pass
- 2026-12-20 Stage 2: pass — no review: no trigger fired
- 2026-12-20 observed: inconclusive

## Deviations
-

## Open questions
-
