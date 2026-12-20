# Queue

Work waiting for the closed loop (spec 14). The owner approves each row before it runs; `intake.py` is the one
writer of this file. Status: new, approved, started: <feature>, blocked: <reason>, done: <feature>, dropped: <reason>.

Last ID: Q-001
| ID | Request | Source | Size | Priority | Status |
|---|---|---|---|---|---|
| Q-001 | Make every false return of AppState.restoreDefaultAbbreviations() (macos/Sources/System/AppState.swift) set a matching abbreviationProblem, like importAbbreviations does, and add a unit test for the parse-failure path. | gh-158 | S | low (Robustness fix; the failure path can't be hit while the built-in list parses (UI-3)) | approved |
