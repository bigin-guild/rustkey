# 2026-12-05-m-staple-app
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-05-m-staple-app.md   (this feature's record for people)
Track: M   (sized up because: release scripts, their test, docs; footprint: 7 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-05
Base: 0e8333a
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 0e8333a tree acdc2ca95997248318789cf56d82561b59af9cc6
Current: Stage 4 – Ship

## Stages
- [x] 1 Define   — the change file, the plan sections below
- [x] 2 Build
- [x] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
-

## Tasks
1. **Notarize and staple the app before packing it** — AC-001 AC-002 AC-003 AC-004
   - Files: `scripts/notarize.sh`, `scripts/package.sh`, `scripts/release.sh`, `scripts/test-staple.sh`, `scripts/test-shell.sh`
2. **Docs** — AC-004
   - Files: `README.md`, `knowledge/runbooks/release.md`

## Public Surface
- none

## Test lock
- `scripts/test-staple.sh` sha256:31894b9b6bb9b4b4d040eb88da04aa9e8b7f644c3dfaad85c38bbb3f480bca44

## Gate log
- 2026-12-05 Stage 1: pass — plan not stopped for approval: low-risk M
- 2026-12-05 Stage 2: pass
- 2026-12-05 review: ran code (new command flag package.sh --notarize); UI and security did not fire, not asked: low risk
- 2026-12-05 Stage 3: fail — round 1: code FAIL (M1, M2, M3, L1); fixing with M4, L2, L3, F1, F2
- 2026-12-05 Stage 2: pass
- 2026-12-05 Stage 3: pass — round 2 PASS; fixing in passing L6, FP1, FP2
- 2026-12-05 Stage 2: pass
- 2026-12-05 Stage 3: pass — code r2 PASS; leftovers fixed and verified

## Deviations
- 2026-12-05 command package.sh --notarize What: a new flag on scripts/package.sh (and notarize.sh accepts a .app). Why: the app must be stapled before it is packed into the read-only image; named in Decisions but not listed as surface at sizing. Effect: release.sh passes it; make dmg is unchanged.
- 2026-12-05 test-change scripts/test-staple.sh What: keeps a Rustkey.app it didn't build; a stand-in hdiutil proves the packed app carries the ticket; new cases for strict package arguments, a trailing-slash bundle, the zip's contents and a failed app submit. Why: code review M1, M2, M4, L1, L3.
- 2026-12-05 test-change scripts/test-staple.sh What: package-args also sets Rustkey.app aside; two failure labels name their case. Why: code review r2 L6, FP2.

## Open questions
-
