# Observe: 2026-12-20-s-q4-brew-failure-line

Verdict: regressed

PR https://github.com/bigin-guild/rustkey/pull/161 merged 2026-12-20T08:42:25Z as dc83d253b; checked against origin/main at 5390151c6.

| Check | Result | Evidence |
|---|---|---|
| CI on the merge commit | inconclusive | no CI run on dc83d253b |
| CI on origin/main | inconclusive | no CI run on 5390151c6 |
| AC-001 | regressed | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Sources |
| AC-002 | listed | manual: Documents are checked by reading them |

## Findings

- observe:2026-12-20-s-q4-brew-failure-line#1 CI on the merge commit: no CI run on dc83d253b
- observe:2026-12-20-s-q4-brew-failure-line#2 CI on origin/main: no CI run on 5390151c6
- observe:2026-12-20-s-q4-brew-failure-line#3 AC-001: `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Sources/App/AboutNotices.swift macos/Sources/App/SettingsView.swift macos/Sources/System/SettingsBackup.swift macos/Sources/App/UpdateCheck.swift macos/Sources
