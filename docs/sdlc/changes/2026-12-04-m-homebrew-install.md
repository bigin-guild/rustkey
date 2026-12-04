# Rustkey installs with Homebrew

## Why

**Request (verbatim):** "add homebrew install, check for update". This change is the Homebrew half; the update check follows as its own change. Today the only way to get Rustkey is to build it, and the repository has no releases. prd.md §10 covers build, signing and distribution.

The owner chose a tap of our own (2026-12-04): a public repo `bigin-io/homebrew-tap` holding `Casks/rustkey.rb`, installed with `brew install --cask bigin-io/tap/rustkey`, with release v0.1.0 published carrying the notarized DMG.

## Decisions

| Decision | Chosen | Ruled out | Why |
|---|---|---|---|
| Where the cask lives | `bigin-io/homebrew-tap`, `Casks/rustkey.rb` | A tap inside this repo; homebrew/cask | The owner chose it. `homebrew-tap` is the name `brew tap bigin-io/tap` resolves without a URL; homebrew/cask turns down little-known apps |
| What a release is | `make release`: the version from `macos/Info.plist`, `make dmg`, `make notarize`, then a GitHub Release `v<version>` carrying `Rustkey.dmg`, then the cask written to `build/rustkey.rb` | Building the DMG in CI | Signing and notarizing need the Developer ID certificate and the notary profile, which live only in this Mac's keychain |
| Refusals before anything is built | A dirty working tree, or a release `v<version>` that already exists | — | A release must match a commit, and a version is published once |
| The cask's contents | `version`, `sha256` of the DMG, `url` to the release asset, `name`, `desc`, `homepage`, `livecheck` (GitHub latest), `depends_on macos: ">= :ventura"` (Info.plist's 13.0), `app "Rustkey.app"`, `zap` of `~/Library/Application Support/Rustkey` and `~/Library/Preferences/dev.rustkey.app.plist`, and a caveat about Accessibility | — | The standard cask stanzas; `zap` names exactly the files Rustkey writes |
| Updating the tap | Copy `build/rustkey.rb` to the tap and push; the runbook says how | `make release` pushing to the tap itself | One manual push per release keeps a second repo's credentials out of the script |

## Acceptance criteria

- **AC-001** prd.md §10: `scripts/cask.sh <version> <dmg>` prints a cask whose `version` is the given version, whose `sha256` is the DMG's SHA-256, whose `url` is `https://github.com/bigin-io/rustkey/releases/download/v#{version}/Rustkey.dmg`, and which installs `Rustkey.app` on macOS 13 or newer and zaps Rustkey's two files.
- **AC-002** `scripts/cask.sh` with a missing DMG or a version that isn't `<n>.<n>.<n>` exits non-zero with an error naming the problem and prints no cask.
- **AC-003** prd.md §10: `make release` stops before building, with an error naming the cause, when the working tree has uncommitted changes or when the release `v<version>` already exists.
- **AC-004** manual, prd.md §10: release v0.1.0 exists on GitHub carrying the notarized, stapled `Rustkey.dmg`, the tap holds `Casks/rustkey.rb` for it, `brew audit --cask --online bigin-io/tap/rustkey` passes, and `brew install --cask bigin-io/tap/rustkey` installs an app that `spctl` accepts.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | scripts/test-release.sh › cask case | `sh ./scripts/test-release.sh` |
| AC-002 | scripts/test-release.sh › cask refusals | `sh ./scripts/test-release.sh` |
| AC-003 | scripts/test-release.sh › release refusals | `sh ./scripts/test-release.sh` |
| AC-004 | manual | Publishing needs the real certificate, notary service, GitHub and Homebrew; done once for v0.1.0 and recorded in Review |

## Must never break

- `make app`, `make dmg` and `make notarize` work as before.
- No credential is written to the repository, a script or a command line (notary profile and `gh` login stay in the keychain).

## Failure modes

- A release published from a dirty tree would not match any commit: AC-003 refuses it.
- A cask whose `sha256` doesn't match the asset fails every install: AC-001 computes it from the DMG that is uploaded.

## Out of scope

- The update check (the next change).
- Building or notarizing in CI.
- Submitting to homebrew/cask.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README has an Install section with the Homebrew command, and its signing section describes `make release`; knowledge/runbooks/release.md covers the release and tap steps
- [x] The change's record links the PRD section it implements — AC-001, AC-003 and AC-004 cite prd.md §10
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — release v0.1.0 published; `brew install --cask --appdir=<scratch> bigin-io/tap/rustkey` installed an app that `spctl` accepts, then uninstalled

## Review

- **Fired and ran:** the code review, because `## Public Surface` names the `make release` command. It ran without asking, as low risk allows. Security and UI did not fire: low risk, and no `areas.ui` or sensitive paths.
- **Round 1:** the built-in `code-review` (high, all findings) → `.sdlc/.work/findings/2026-12-04-m-homebrew-install/code-reviewer-r1.md` → FAIL. Nine findings, none high; I rated every one a bug in this change, and all are fixed test first:
  - **CR1:** an unpushed HEAD is refused before the build. The script asks `bigin-io/rustkey` through `gh api`.
  - **CR2:** `gh` must be logged in, and only "release not found" counts as no release.
  - **CR3:** the runbook's tap steps work on a new tap and on a second clone.
  - **CR4:** a tag without a release is refused.
  - **CR5:** the release stays a draft until the cask is written, and a failure prints how to recover.
  - **CR6:** every `gh` call is pinned to `--repo bigin-io/rustkey`.
  - **CR7:** the cask quits the running app on upgrade and uninstall. The published tap cask was regenerated too.
  - **CR8:** the version check matches the whole string.
  - **CR9:** the test names a missing `ruby`.
- **Round 2:** `sdlc:code-reviewer` → `code-reviewer-r2.md` → PASS. CR1–CR9 are gone, and no fix added a high bug. The low bugs it found are fixed test first:
  - **CR2-1:** a failed `git status` or tag lookup stops the script instead of reading as empty.
  - **CR2-6:** the commit and tag checks ask `bigin-io/rustkey`, not `origin`.
  - **CR2-7:** the version is checked before the build, through `cask.sh --check-version`.
  - **CR2-8:** a failing `shasum` stops `cask.sh`.
  - **CR2-9:** `gh auth status --hostname github.com`.
  - **CR2-F1:** README and the runbook list every refusal.
  - A read-only probe confirmed that the real `gh` and `git` lookups behave as the test fakes do.
- **Tickets:**
  - **CR2-10 (unconfirmed):** whether `gh release view` finds a leftover draft. If it doesn't, a rerun after an undeleted draft would create a second draft. The hint tells the user to delete the draft first. Probing it means creating a draft on the real repository, which this change did not do.
  - **CR2-11 (test gap, 4/10):** no test drives the publish path (draft, cask, publish, hint), because `package.sh` can't be stubbed through PATH.
- **AC-004 (manual):**
  - Release v0.1.0 is at https://github.com/bigin-io/rustkey/releases/tag/v0.1.0, tagged at `cb8382c`, whose app sources this change leaves unchanged. It carries `Rustkey.dmg`, notarized (Accepted) and stapled; `spctl` reports `source=Notarized Developer ID`.
  - `bigin-io/homebrew-tap` exists with `Casks/rustkey.rb`, and `brew audit --cask --online` passes.
  - Installing into a scratch `--appdir` gave an app `spctl` accepts, and it was then uninstalled. The older, non-Developer-ID `/Applications/Rustkey.app` on this Mac was left untouched.
- **Drift:**
  - v0.1.0 was published by hand, not with `make release`, because this change's scripts were uncommitted.
  - The test file changed twice after its red step, re-proven failing at `cb8382c` each time.
  - The tap cask was updated for CR7.
  - All are logged as deviations.
- **Lessons filed:** [knowledge/runbooks/release.md](../../../knowledge/runbooks/release.md) (`--target` needs a full SHA; Homebrew 7 tap trust; testing a cask without touching `/Applications`), and one recurring defect, a lookup inside `$(...)` that fails open.
