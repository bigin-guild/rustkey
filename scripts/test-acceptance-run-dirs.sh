#!/bin/sh
# Every acceptance test's Run command in docs/sdlc/changes/*.md must work in a fresh checkout:
# sdlc's observe runs it in a new detached worktree, where git-ignored folders such as .sdlc/.work
# and rust/target don't exist yet. A command that writes its binary with `-o <dir>/<file>` must
# make that folder first: `mkdir -p <dir>` (or a folder inside it), or, for rust/target itself,
# a `cargo build` before it. Absolute paths (/tmp/...) are left alone.
# Run: sh ./scripts/test-acceptance-run-dirs.sh
cd "$(dirname "$0")/.." || exit 1
awk '
/^\| AC-/ {
    rest = $0
    while (match(rest, /-o [^ \/`][^ `]*/)) {
        out = substr(rest, RSTART + 3, RLENGTH - 3)
        before = substr($0, 1, length($0) - length(rest) + RSTART - 1)
        rest = substr(rest, RSTART + RLENGTH)
        n = split(out, parts, "/")
        if (n < 2) continue
        dir = substr(out, 1, length(out) - length(parts[n]) - 1)
        made = 0
        # Every folder named after a mkdir -p before the output.
        tmp = before
        while (match(tmp, /mkdir -p [^&;|`]*/)) {
            m = substr(tmp, RSTART + 9, RLENGTH - 9)
            tmp = substr(tmp, RSTART + RLENGTH)
            k = split(m, made_dirs, " ")
            for (i = 1; i <= k; i++)
                if (made_dirs[i] == dir || index(made_dirs[i], dir "/") == 1) made = 1
        }
        if (dir == "rust/target" && index(before, "cargo build") > 0) made = 1
        if (!made) {
            printf "%s:%d: writes %s without making %s first\n", FILENAME, FNR, out, dir
            bad = 1
        }
    }
}
END {
    if (bad) { print "acceptance run dirs: FAIL"; exit 1 }
    print "acceptance run dirs: every Run command makes its output folder"
}
' docs/sdlc/changes/*.md
