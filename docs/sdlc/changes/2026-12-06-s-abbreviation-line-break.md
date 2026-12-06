# Say "no line breaks" when an expansion with one is refused

## Why

**Request (verbatim):** "work on the open todo items next". This is review ticket CR3-3 of [2026-12-05-m-user-abbreviations](2026-12-05-m-user-abbreviations.md), in docs/sdlc/todo.md: "Abbreviations: say 'no line breaks' when an expansion pasted with one is refused."

**Proof:** in Settings → Typing → Abbreviations → Edit…, the user pastes an expansion that spans two lines and clicks Add. The entry is refused, which is right, since abbreviations.tsv holds one entry per line. But the sheet says "A shortcut is 1–32 letters or digits, and an expansion 1–500 characters.", and the pasted text may meet both of those limits. The user isn't told what to change.

**Root cause:** `AbbreviationStore.replace(with:)` returns `.invalidEntry` for every entry that reads back differently, and a line break is one of those. This is Settings → Abbreviations, [prd.md § 7.4](../prd.md).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A new problem, `.lineBreak`, for an entry refused because its expansion holds a line break (`\n` or `\r`), which would split it in the one-entry-per-line file. Only the message changes: what is refused stays the same, so a backup that passes its check still restores. The sheet says: "An expansion is one line, with no line breaks." / "Phần thay bằng chỉ có một dòng, không xuống dòng." ("phần thay bằng", as the pane's lines say) | Joining the lines with a space | The user pasted the text on purpose. Rewriting it silently could insert an expansion the user didn't mean |
| It is a notice, like the other refused entries: it shows in the sheet and goes when the sheet closes | | The same rule as `.invalidEntry` |

## Acceptance criteria

- **AC-001** Given the Abbreviations sheet, when an expansion with `\n`, `\r\n` or `\r` is added, then it is refused, the list and the engine are unchanged, and the problem is `.lineBreak`. Other bad entries still get `.invalidEntry`.
- **AC-002** Given `.lineBreak`, then the sheet's line reads "An expansion is one line, with no line breaks." in English and its Vietnamese copy, and the pane's footer keeps its hint.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/AbbreviationsTests.swift › importAndExport | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/AbbreviationsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/abbreviations-tests && rust/target/abbreviations-tests importAndExport` |
| AC-002 | macos/Tests/LocalizationTests.swift › vietnameseCopy, englishCopy | `scripts/test-shell.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (an expansion is one line, and Settings says so), CHANGELOG, todo; design-system.md's sheet notices already cover it
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — evidence: expansions with `\n`, `\r\n` and `\r` added through AppState are refused with `.lineBreak`, the list and engine unchanged (AbbreviationsTests); the sheet's line in both languages (LocalizationTests)

## Must never break

- Imports keep reading one entry per line, CRLF included.
- A `#` shortcut, a NUL, or an entry over the limits is still refused as before.

## Out of scope

- Multi-line expansions.

## Review

**What fired:** UI (the Abbreviations sheet in `macos/Sources/App`). Code and security didn't: no public surface changed, and risk is low.

**Round 1.** `sdlc:ui-reviewer` PASS.
- L2, ticketed: the todo for refusals VoiceOver doesn't announce now covers the Abbreviations sheet as well as Learned Words.
- L1 (the new string's place in vi.lproj), accepted: the file isn't strictly sorted ("Add" follows "Add another…"), and the line sits beside the refusal it refines.
- Build note: only entries already refused get the new message, so a backup whose expansion holds U+2028 still restores. The test's U+2028 case became a lone `\r` (in Deviations).

**Lessons filed:** none.
