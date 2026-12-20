# Acceptance test commands make their output folder

## Why

**Request (queue row Q-010, verbatim):** "Observe 2026-12-20-s-q4-brew-failure-line: AC-001 regressed (`cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift m)"

Observe on [2026-12-20-s-q4-brew-failure-line](2026-12-20-s-q4-brew-failure-line.md) (`observe.md`, finding #3) reported its AC-001 as regressed: the Run command failed at origin/main (5390151c6) and at the merge commit (dc83d253b).

**Proof:** the same command passes in the owner's checkout at 5390151c6 ("update check tests: all cases pass", exit 0). Observe runs each Run command in a new detached worktree (`git worktree add --detach`), and a fresh worktree has no `.sdlc/.work/`: it is git-ignored (`.gitignore:6`). `swiftc … -o .sdlc/.work/update-check-tests` then fails at the link step (`ld: open() failed, errno=2 (No such file or directory)`), at head and at the merge alike, so observe reads it as a regression.

**Root cause:** the Run command writes its binary into a git-ignored folder it never makes. The code still works; the record's command doesn't run in a fresh checkout. The same class is in 18 change files: 47 Run cells write into `.sdlc/.work/` and 9 into `rust/target/` with no `mkdir -p` and no `cargo build` before them.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Prefix each such Run cell with `mkdir -p <its output folder> && ` | Changing only q4's AC-001 | Every one of them fails the same way the next time observe runs it; one fix for the class |
| A script test, `scripts/test-acceptance-run-dirs.sh`, fails on any Run cell writing `-o <relative dir>/<file>` without a `mkdir -p` of that folder (or one inside it) before it; `rust/target` itself also counts as made by a `cargo build` before it | Running every command in a fresh worktree as the test | That builds the whole app once per AC, minutes per run; the check that matters is the folder, and the script keeps it from coming back |
| Absolute outputs (`/tmp/...`) are left alone | Moving them under the repo | `/tmp` always exists |
| Only the Run cells change; the tests and the code stay as they are | Rewriting old commands for files since renamed | Out of this change: observe found no other failure |

## Acceptance criteria

- **AC-001**: Every acceptance Run command in `docs/sdlc/changes/*.md` that writes `-o <relative folder>/<file>` makes that folder first, so q4's AC-001 runs in a fresh worktree.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | scripts/test-acceptance-run-dirs.sh › main | `sh ./scripts/test-acceptance-run-dirs.sh` |

## Must never break

- Each changed Run command still runs the same test binary as before: only `mkdir -p <folder> && ` is added in front.
- The Test cells (`file › name`) are unchanged, so `verify.py` maps the same tests.

## Out of scope

- CI on the merge commit and on origin/main (Q-008, Q-009, Q-011, Q-012): CI runs on pull requests only.
- Run commands that fail in a fresh checkout for another reason (none found).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — n/a: no app behaviour changed; the records' Run commands and a gotcha (knowledge/gotchas/acceptance-run-fresh-checkout.md) changed
- [x] The change's record links the PRD section it implements — n/a: a fix to the sdlc records, no PRD section; the queue row is quoted in Why
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: no app change; tried by hand instead: q4's fixed AC-001 command run in a fresh `git worktree add --detach` at 5390151 printed "update check tests: all cases pass", exit 0

## Review

No review ran: no trigger fired (risk low, no `areas.ui` path, no public surface).

**Lessons filed:** [knowledge/gotchas/acceptance-run-fresh-checkout.md](../../../knowledge/gotchas/acceptance-run-fresh-checkout.md).
