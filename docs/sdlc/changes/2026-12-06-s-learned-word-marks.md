# Refuse a learned word typed with marks

## Why

**Request (verbatim):** "work on the open todo items next". This is the first open item of docs/sdlc/todo.md: "Settings' learned-word Add accepts a word with Vietnamese marks (`rồi`), which never matches typed keys; refuse it or explain (code review L2 of the learned-words change)."

A learned word is the keys the user types (`rows`), compared with the raw keys at the end of a word. A word with Vietnamese marks, such as `rồi`, is never what the keys were, so it is stored and never used, and the user isn't told. This is Settings' personal dictionary, [prd.md § 7.4](../prd.md).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Add refuses a word with a letter that carries a Vietnamese mark: a tone (grave, acute, hook above, tilde, dot below), a circumflex, a breve, a horn, or `đ`. It is checked on the letters' decomposed form, so precomposed and combining input are both caught | Asking the keyboard layout which characters it can type | A layout that types `é` or `ô` directly is rare among Rustkey's users, and Telex and VNI make those marks from plain keys. Checking the layout is a separate, larger change |
| Settings says why: "Type the word's keys, without marks: rows, not rớ." / "Gõ các phím của từ, không dấu: rows, không phải rớ." It replaces the line under the field, as the other refusals do, with the same beep | Silently stripping the marks | Stripping would store a word the user didn't type |
| Only Add refuses. A list restored from a backup, or one already saved, keeps any marked word, which stays harmless | Refusing it at restore or load | A backup with such a word would then be refused whole, for a word that does nothing |

## Acceptance criteria

- **AC-001** Given Settings → Learned Words, when a word with a Vietnamese mark (`rồi`, `rớ`, `Đi`, or `ô` typed as `o` and a combining circumflex) is added, then it is refused and the list and its file are unchanged; a word of plain keys (`rows`) is still added.
- **AC-002** Given a refused marked word, then the line under the field says why, in English and Vietnamese; a word with a space still gets the "one word" line.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/LearnedWordsTests.swift › manualAddFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/learned-words-tests && rust/target/learned-words-tests` |
| AC-002 | macos/Tests/LocalizationTests.swift › vietnameseCopy, englishCopy | `scripts/test-shell.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (Edit… adds a word by its keys, without marks), design-system.md (the sheet's refusals), CHANGELOG, todo
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — evidence: marked words added through AppState are refused with the list and file unchanged, and `rows` still restores when typed through the engine (LearnedWordsTests); the line under the field is the refusal's copy in both languages (LocalizationTests)

## Must never break

- Plain-key words are added, saved and restored as before.
- Restoring a backup and loading the saved list are unchanged.

## Out of scope

- Checking which characters the current keyboard layout can type.
- Removing marked words already in a saved list or a backup.

## Review

**What fired:** UI (a Settings sheet in `macos/Sources/App`). Code and security didn't: no public surface changed, and risk is low.

**Round 1.** `sdlc:ui-reviewer` PASS.
- L4, fixed: the design-system paragraph is rewrapped.
- L1 (reuse the caption's Vietnamese wording), accepted: "không dấu" reads naturally and matches the Decisions. L2 (the example is Telex only), accepted: the caption it replaces has the same example.
- L3, ticketed in todo: the sheet's refusals reach VoiceOver only as a beep, for every refusal, not just this one.

**Lessons filed:** none.
