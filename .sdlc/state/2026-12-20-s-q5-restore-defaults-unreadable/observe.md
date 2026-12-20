# Observe: 2026-12-20-s-q5-restore-defaults-unreadable

Verdict: inconclusive

PR https://github.com/bigin-guild/rustkey/pull/162 merged 2026-12-20T08:47:19Z as 5390151c6; checked against origin/main at 5390151c6.

| Check | Result | Evidence |
|---|---|---|
| CI on the merge commit | inconclusive | no CI run on 5390151c6 |
| CI on origin/main | inconclusive | no CI run on 5390151c6 |
| AC-001 | pass | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AbbreviationsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/abbreviations-tests && rust/target/abbreviations-tests restoreDefaultsFailureAfterFailedSave` exit 0 at head |

## Findings

- observe:2026-12-20-s-q5-restore-defaults-unreadable#1 CI on the merge commit: no CI run on 5390151c6
- observe:2026-12-20-s-q5-restore-defaults-unreadable#2 CI on origin/main: no CI run on 5390151c6
