# Observe: 2026-12-20-s-gh-158-restore-defaults-problem

Verdict: inconclusive

PR https://github.com/bigin-guild/rustkey/pull/160 merged 2026-12-20T08:27:55Z as 97d8d05eb; checked against origin/main at 5390151c6.

| Check | Result | Evidence |
|---|---|---|
| CI on the merge commit | inconclusive | no CI run on 97d8d05eb |
| CI on origin/main | inconclusive | no CI run on 5390151c6 |
| AC-001 | pass | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AbbreviationsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/abbreviations-tests && rust/target/abbreviations-tests restoreDefaultsFailure` exit 0 at head |
| issue gh-158 | pass | closed; 1 comment(s) after the merge |

## Findings

- observe:2026-12-20-s-gh-158-restore-defaults-problem#1 CI on the merge commit: no CI run on 97d8d05eb
- observe:2026-12-20-s-gh-158-restore-defaults-problem#2 CI on origin/main: no CI run on 5390151c6
