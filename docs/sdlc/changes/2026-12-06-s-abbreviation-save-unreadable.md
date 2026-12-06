# Say both problems when an abbreviation save fails after an unreadable file

## Why

**Request (verbatim):** "work on the open todo items next". This is review ticket CR3-2 of [2026-12-05-m-user-abbreviations](2026-12-05-m-user-abbreviations.md), in docs/sdlc/todo.md: "Abbreviations: when a save fails while abbreviations.tsv is unreadable, show both problems, not only 'not saved'."

**Proof:** abbreviations.tsv fails to parse at line 2, so Rustkey uses the built-in list and Settings says "Line 2 of abbreviations.tsv can't be read, so the built-in list is in use…". The folder then becomes read-only and the user adds a shortcut. The save fails, and Settings now says only "Rustkey couldn't save your abbreviations. The previous list is still in use." The user is no longer told the file is unreadable, or that the list in use is the built-in one.

**Root cause:** `AbbreviationStore.replace(with:)` sets `lastingProblem = .notSaved` on a failed save. That overwrites `.unreadableFile(line:)`, and there is one lasting problem. This is Settings → Typing → Abbreviations, [prd.md § 7.4](../prd.md).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A new problem, `.notSavedUnreadable(line:)`, set when a save fails while the file read at launch is still unread. It says: "Rustkey couldn't save your abbreviations, and line 2 of abbreviations.tsv can't be read, so the built-in list is still in use." Line 0 (not text): "Rustkey couldn't save your abbreviations, and can't read abbreviations.tsv, so the built-in list is still in use." In Vietnamese: "Rustkey không lưu được danh sách từ tắt, và không đọc được dòng 2 của abbreviations.tsv, nên vẫn đang dùng danh sách có sẵn." and "Rustkey không lưu được danh sách từ tắt, và không đọc được abbreviations.tsv, nên vẫn đang dùng danh sách có sẵn." ("từ tắt", as the pane's other lines say) | Showing the two existing lines one after the other | One sentence that says both is shorter, and "the previous list" would be wrong: the list in use is the built-in one |
| It is lasting, like the two it joins: the pane's footer and the sheet show it, closing the sheet brings it back, and a save that succeeds clears it | | The same rules as "not saved" and the unreadable file |

## Acceptance criteria

- **AC-001** Given abbreviations.tsv unreadable at line 2 and a folder that can't be written, when a shortcut is added, then it is refused, the problem is `.notSavedUnreadable(line: 2)` and stays after the sheet closes, and once the folder is writable a save succeeds and clears it.
- **AC-002** Given that problem, then the pane's footer and the sheet show the combined line, in English and Vietnamese, for a line number and for a file that isn't text.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/AbbreviationsTests.swift › failuresKeepTheList | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AbbreviationsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/abbreviations-tests && rust/target/abbreviations-tests failuresKeepTheList` |
| AC-002 | macos/Tests/LocalizationTests.swift › vietnameseCopy, englishCopy | `scripts/test-shell.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (Settings names the bad line even when a save then fails), design-system.md (the footer's lasting problems), CHANGELOG, todo
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — evidence: a real unreadable abbreviations.tsv in a folder made read-only, then writable again, driven through AppState (AbbreviationsTests); the footer and sheet copy in both languages (LocalizationTests)

## Must never break

- A save that fails with a readable file still says "not saved", and an unreadable file with no failed save still says which line.
- The unreadable file is still kept as `.bak` before the first save that succeeds.

## Out of scope

- The line-break refusal (CR3-3), its own change.

## Review

**What fired:** UI (the Abbreviations pane and sheet in `macos/Sources/App`). Code and security didn't: no public surface changed, and risk is low.

**Round 1.** `sdlc:ui-reviewer` PASS.
- L3, fixed: design-system.md names the combined problem among the footer's lasting ones.
- L1 (add "Your next change keeps that file as abbreviations.tsv.bak."), accepted: the combined line is already the longest in the pane, and the `.bak` sentence shows again once the folder can be written and only the unreadable file is left. L2 (the comma before "and"), accepted: the Vietnamese reads naturally with it, and the English mirrors it.

**Lessons filed:** none.
