---
type: gotcha
title: Acceptance Run commands run in a fresh checkout
description: observe runs them in a new worktree; make git-ignored output folders first
---

sdlc's observe runs each acceptance test's Run command from the change file in a new
detached worktree. Git-ignored folders such as `.sdlc/.work/` and `rust/target/` don't
exist there, so `swiftc … -o .sdlc/.work/x` fails at the link step (`ld: open() failed,
errno=2`) and observe reports the feature as regressed, though the code is fine
(Q-010, 2026-12-20).

Start such a command with `mkdir -p <output folder> && `. A `cargo build` before it makes
`rust/target` itself, not a folder inside it. `sh ./scripts/test-acceptance-run-dirs.sh`
checks every change file.
