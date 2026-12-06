# Escape learns a word only the second time, and can be turned off

## Why

**Request (verbatim):** "tao thường xuyên dùng esc, nên lỗi ban nãy sẽ hay xảy ra mà không hay biết, có giải pháp nào tốt hơn không?" The user chose "A: Học ở lần 2" and "D: Tùy chọn tắt Esc".

Escape right after a converted word gives back the typed keys and, at once, stores them as a learned word: from then on the word stays unconverted in every app. Someone who presses Escape by habit (to close Spotlight, a dialog or a menu) teaches Rustkey words without noticing. That happened in this session: closing Spotlight taught `tieengs` and `vieetj`. Learned words are prd.md § 7.4's personal dictionary.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The first Escape that rolls a word back only gives back its keys; rolling back the same keys a second time learns them. Words rolled back once are held in memory, not saved, so a relaunch starts over | Saving the words rolled back once | A word rolled back once is typed text the user didn't choose to keep; constitution § III keeps typed text off the disk |
| The words rolled back once are capped at 100; the oldest goes first | No cap | A long session would otherwise keep every word rolled back |
| Settings → Learned Words gets a switch, "Escape gives back the typed keys", on by default. Off: Escape ends the word and reaches the app, and nothing is rolled back or learned | Turning off only the learning | The user asked to turn Escape off; with it off, an English word that needs Escape is typed and then fixed by hand or added in Edit… |
| The switch is in the backup (`escapeRestores`); an older backup without it leaves it as it is | | Every setting is in the backup (Settings → General → Backup) |
| `AppState.learn` keeps adding a word at once; Escape goes through a new `escapeRolledBack` | Changing `learn` | Restore and tests call `learn` to add a word directly |

## Acceptance criteria

- **AC-001** Given a word rolled back with Escape for the first time, then it isn't learned: not in the list, not in `learned_words.txt`, and the engine still converts it.
- **AC-002** Given the same keys rolled back a second time, with other words rolled back between, then the word is learned (list, file and engine); after a relaunch, a word rolled back once before it needs two more.
- **AC-003** Given "Escape gives back the typed keys" is off, when Escape is pressed right after a converted word, then Escape reaches the app, the word ends, and nothing is rolled back or learned.
- **AC-004** The switch is on by default, persists across a relaunch, and is saved and restored by Backup.
- **AC-005** The switch and the Learned Words footer read in English and Vietnamese: "Escape gives back the typed keys" / "Esc trả từ về phím đã gõ"; with the switch on the footer says that rolling the same word back twice learns it ("học"), and with it off that Escape ends the word and reaches the app.
- **AC-006** With the switch off, Escape keeps a pending sentence capital, as it does with the switch on.
- **AC-007** Clear and turning the switch off forget the words rolled back once; a second Escape whose save fails keeps the roll-back, so the next one learns the word; at most the last 100 words rolled back once are held, the oldest dropped first.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/LearnedWordsTests.swift › escapeTwiceFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/learned-words-tests && rust/target/learned-words-tests` |
| AC-002 | macos/Tests/LearnedWordsTests.swift › escapeTwiceFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/learned-words-tests && rust/target/learned-words-tests` |
| AC-003 | macos/Tests/KeyProcessorTests.swift › escapeOffPassesTheKeyAndEndsTheWord | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/Input/KeyProcessor.swift macos/Sources/Input/TextInjector.swift macos/Sources/Input/InjectionStrategy.swift macos/Sources/Input/KeyLayout.swift macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/KeyProcessorTests.swift -L rust/target/release -lrustkey_ffi -framework Carbon -framework AppKit -o rust/target/key-processor-tests && rust/target/key-processor-tests` |
| AC-004 | macos/Tests/LearnedWordsTests.swift › escapeSettingFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/learned-words-tests && rust/target/learned-words-tests && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/System/SettingsBackup.swift macos/Tests/SettingsBackupTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/settings-backup-tests && rust/target/settings-backup-tests` |
| AC-006 | macos/Tests/KeyProcessorTests.swift › escapeOffKeepsTheSentenceCapital | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/Input/KeyProcessor.swift macos/Sources/Input/TextInjector.swift macos/Sources/Input/InjectionStrategy.swift macos/Sources/Input/KeyLayout.swift macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/KeyProcessorTests.swift -L rust/target/release -lrustkey_ffi -framework Carbon -framework AppKit -o rust/target/key-processor-tests && rust/target/key-processor-tests` |
| AC-007 | macos/Tests/LearnedWordsTests.swift › escapeForgetFailures | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/learned-words-tests && rust/target/learned-words-tests` |
| AC-005 | macos/Tests/LocalizationTests.swift › vietnameseCopy, englishCopy | `cargo build --release --manifest-path rust/ffi/Cargo.toml && sh scripts/test-localization.sh vi && sh scripts/test-localization.sh en` |

## Must never break

- With the switch on, the first Escape after a converted word still gives back the typed keys, as before.
- Words already learned, Edit… and Clear, and restoring a backup's learned words work as before.
- A backup made before this change restores without touching the switch.
- No typed text is saved except a word the user rolled back twice or added (constitution § III).

## Out of scope

- Letting Escape reach the app while it also rolls the word back (option B).
- A notice when a word is learned (option C).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (English words, Quick consonants, Settings, privacy: words rolled back once are held in memory), design-system.md (the switch and the footer), knowledge/gotchas/testing-the-event-tap.md, CHANGELOG, todo
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — keys posted at the HID tap in TextEdit with the built app: the first Escape after `tiếng` gave `tieengs` with learned_words.txt empty; the second learned `tieengs`. The test's learned word was removed afterwards

## Review

**What fired:** code (six source files) and UI (`macos/Sources/**`). Security didn't: risk is low.

**Round 1.**
- Built-in code review FAIL, all fixed test first:
  - CR1-1: with the switch off, Escape cleared a pending sentence capital (AC-006, new FFI `vietkey_end_word`).
  - CR1-2: Clear and the switch kept the words rolled back once.
  - CR1-3: a failed save lost the first roll-back (AC-007).
  - CR1-4: stale comments, fixed.
  - CR1-5: no test for the 100-word cap, now in AC-007.
- `sdlc:ui-reviewer` PASS:
  - UR1-M1, fixed: the Vietnamese footer says "học", the term Learned Words uses.
  - UR1-M2, fixed: the footer follows the switch.
  - Lows accepted: "Esc" in the new strings (AC-005 fixes the toggle text); "roll back" stays as README uses it.
  - The proposed design-system entry for the key's Vietnamese name is left to the owner.

**Round 2.** `sdlc:code-reviewer` PASS: every round 1 finding gone, no new high or medium.
- F2-2 and F2-3 fixed: a stale comment in rust/ffi and the testing gotcha.
- F2-1, low, ticketed in todo: with the switch off, Escape with a modifier, in English mode or under Secure Input keeps a pending sentence capital.

**Trust anchor:** AC-005's wording changed and AC-006 and AC-007 were added after Review started; the user accepted.

**Lessons filed:** none beyond the testing gotcha's update.
