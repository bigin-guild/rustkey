# 2026-12-04-m-homebrew-install
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-04-m-homebrew-install.md   (this feature's record for people)
Track: M   (sized up because: —; footprint: 7 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-04
Base: cb8382c
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: cb8382c tree a44898ff6004221b3899929ca954365f26af33e9
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Owner chose own tap bigin-io/homebrew-tap and publishing v0.1.0 (2026-12-04)
- Developer ID identity and notary profile rustkey-notary exist on this Mac; package.sh refuses a non-Developer-ID app
- Defaults live in ~/Library/Preferences/dev.rustkey.app.plist; learned words in ~/Library/Application Support/Rustkey

## Tasks
1. **Cask generator and release script** — AC-001 AC-002 AC-003
   - Files: `scripts/cask.sh`, `scripts/release.sh`, `scripts/test-release.sh`, `scripts/test-shell.sh`, `Makefile`
2. **README install and release runbook** — AC-004
   - Files: `README.md`, `knowledge/runbooks/release.md`, `knowledge/index.md`

## Public Surface
- command `make release` — AC-003

## Test lock
- `scripts/test-release.sh` sha256:9dd3bec6504043943df0151b11609c787c544d636fbc039013760eaadfe24789

## Gate log
- 2026-12-04 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-04 AC-004: v0.1.0 released with notarized stapled DMG (spctl: Notarized Developer ID); bigin-io/homebrew-tap created with Casks/rustkey.rb; brew audit --cask --online passes; install via --appdir scratch accepted by spctl, then uninstalled; /Applications/Rustkey.app (older, non-Developer-ID copy) left untouched
- 2026-12-04 Stage 2: pass
- 2026-12-04 review: ran code-review (Code: Public Surface is not none), not asked: low risk
- 2026-12-04 Stage 3: fail — code-review r1 FAIL: CR1-CR9 bugs, fixing test first
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass — code-reviewer r2 PASS; fixing low bugs CR2-1 CR2-6 CR2-7 CR2-8 CR2-9 and CR2-F1, test first
- 2026-12-04 Stage 2: pass
- 2026-12-04 Stage 3: pass

## Deviations
- 2026-12-04 release v0.1.0 What: published by hand (package.sh, notarize.sh, gh release create --target cb8382c, cask.sh) instead of make release. Why: make release needs a clean tree, and this change's scripts are not committed yet; the app sources are identical at cb8382c. Effect: none on the code; make release is exercised by its refusal tests.
- 2026-12-04 test-change scripts/test-release.sh What: adds refusals for an unpushed HEAD, a logged-out gh, a failing release lookup, an existing tag and gh without --repo; uninstall quit in the cask; multi-line and trailing-space versions; a ruby presence check. Why: code-review r1 CR1, CR2, CR4, CR6, CR7, CR8, CR9.
- 2026-12-04 tap cask What: bigin-io/homebrew-tap Casks/rustkey.rb regenerated with uninstall quit and pushed; audit passes. Why: CR7 applies to the published cask too. Effect: none on this repo.
- 2026-12-04 test-change scripts/test-release.sh What: adds an unreadable DMG, --check-version, a failing git status, a failing tag lookup, the pinned-repo commit and tag lookups, and gh auth with --hostname. Why: code-reviewer r2 CR2-1, CR2-6, CR2-7, CR2-8, CR2-9.

## Open questions
-
