# Queue

Work waiting for the closed loop (spec 14). The owner approves each row before it runs; `intake.py` is the one
writer of this file. Status: new, approved, started: <feature>, blocked: <reason>, done: <feature>, dropped: <reason>.

Last ID: Q-005
| ID | Request | Source | Size | Priority | Status |
|---|---|---|---|---|---|
| Q-001 | Make every false return of AppState.restoreDefaultAbbreviations() (macos/Sources/System/AppState.swift) set a matching abbreviationProblem, like importAbbreviations does, and add a unit test for the parse-failure path. | gh-158 | S | low (Robustness fix; the failure path can't be hit while the built-in list parses (UI-3)) | done: 2026-12-20-s-gh-158-restore-defaults-problem |
| Q-002 | Re-run the Intel app benchmark with Rustkey 0.3.0 or later and update the published app numbers that are still from 0.2.0. | todo:2e44700a53 | S | low (Cập nhật số liệu; cần máy Intel Mac) | approved |
| Q-003 | Make AppState.restoreDefaultAbbreviations set abbreviationProblem on every false return, including when the built-in list fails to parse, so the sheet never announces an older problem. | todo:b1c4f6b270 | S | low (Không xảy ra khi built-in list parse được; chỉ là phòng hờ) | approved |
| Q-004 | Check by hand that a Terminal window with other tabs stays open after Homebrew "Update Now", and consider an echo saying Rustkey wasn't updated when brew fails. | todo:d44e9372a4 | S | low (Kiểm tra tay và polish ngoài spec) | done: 2026-12-20-s-q4-brew-failure-line |
| Q-005 | Make a Restore Defaults refused because the built-in list doesn't parse set `.notSavedUnreadable(line:)` instead of `.notSaved` when abbreviations.tsv was unreadable at launch, as a failed save does, so the sheet keeps the unreadable-file notice. | todo:cc71c7d6d9 | S | low (Latent edge case: can't happen while the built-in list parses (UI-1, review 2026-12-20). Same area as T-045/T-050) | done: 2026-12-20-s-q5-restore-defaults-unreadable |
