# Back up and restore settings to and from a file

## Why

**Request (verbatim):** "immplement likely worth building list and worth considering list". This is item 8 of docs/sdlc/todo.md: "Back up and restore settings to and from a file."

UniKey and OpenKey save their settings to a file so a new Mac, or a reinstall, starts where the old one left off (competitor gap list, user-approved 2026-12-05). Rustkey's settings are spread across its preferences, abbreviations.tsv and learned_words.txt. This puts them in one file the user picks. It is Settings, [prd.md § 7.4](../prd.md).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Settings → General gets a "Backup" section with a "Settings file" row: "Back Up…" saves a file, and "Restore…" opens one. The footer says "Holds your settings, abbreviations, learned words and remembered apps." VoiceOver reads the buttons as "Back up settings" and "Restore settings". In Vietnamese: "Sao lưu", "Tệp cài đặt", "Sao lưu…", "Khôi phục…", "Gồm cài đặt, gõ tắt, từ đã học và ứng dụng đã nhớ của bạn.", "Sao lưu cài đặt", "Khôi phục cài đặt" (Gõ tắt is the fixed term for abbreviations) | A menu item; separate files per list | One place, beside the other app-wide settings. The lists already have their own import and export where they make sense (abbreviations) |
| The backup is one JSON file, "Rustkey Settings.json", with `"format": "Rustkey settings"` and `"version": 1`. It holds: default language, remembered apps, input method, tone style, Capitalize sentences, Quick Telex, Quick consonants, the switch shortcut (on or off, keycode, modifiers), the Globe key, the menu-bar badge, the interface language, abbreviations (`[{"shortcut", "expansion"}]`) and learned words | A property list; TSV | JSON reads and diffs plainly, and Foundation decodes it with no dependency |
| Open at login is left out | Including it | It is the system's Login Items state, not a Rustkey preference, and turning it on can need the user's approval in System Settings |
| Restore replaces: every setting in the file takes effect at once (engine, menu, Settings), and the lists (apps, abbreviations, learned words) become the file's. It first asks: "Restore settings from this backup?", "Your current settings, abbreviations, learned words and remembered apps are replaced.", with Restore and Cancel | Merging lists | A restore should leave the Mac as the backup was. Abbreviations already offer a merging import |
| A key missing from the file leaves that setting as it is, and an unknown key is ignored | Requiring every key | A later version can add a setting, and a hand-trimmed file still restores what it has |
| The whole file is checked before anything changes. A file that isn't JSON, lacks the format, has a version below 1, has a value Rustkey doesn't know, has an abbreviation or learned word Settings would refuse, or is over 10 MB is refused: "This file isn't a Rustkey backup" / "Nothing was changed." A file that can't be read: "Rustkey couldn't read this file" / "Nothing was changed." A higher version: "This backup is from a newer Rustkey" / "Update Rustkey, then restore it. Nothing was changed." Each alert has a short title and a detail line, like the app's other alerts | Restoring the valid part | Half a restore is worse than none, and the message can say nothing changed. A backup is a few kilobytes, so the cap only stops a wrong file from blocking Settings |
| If writing abbreviations.tsv or learned_words.txt fails during restore, the alert says "Some of the backup wasn't restored" / "Rustkey couldn't save the abbreviations or learned words. Try again." The preferences are restored first, since they can't fail | | The two files are the only steps that can fail. Stopping between them can't be made atomic without a journal |
| A save that fails (a read-only or full folder) shows "Rustkey couldn't save the backup" / "Choose another folder and try again." and leaves nothing behind | The system's error text | It is untranslated and names a POSIX code |
| The saved file is readable by the user only: it is written to a new 0600 file beside the target and renamed into place, so it is never readable by others, even briefly or on a volume that refuses a permission change | Writing, then changing the mode | It holds learned words, and the user may save it in a shared folder |
| `SettingsBackup` (a new file, macos/Sources/System/SettingsBackup.swift) builds and checks the file. `AppState.backup()` and `AppState.restore(_:)` apply it through the existing setters. `LearnedWords.replace(with:)` saves the list once | Restoring word by word through `add` | One write, and one refusal for the whole list |

## Acceptance criteria

- **AC-001** Given any settings, when they are backed up, then the file is JSON with the format and version 1, and it holds each setting above, the abbreviations, the learned words and the remembered apps, but not Open at login.
- **AC-002** Given a backup, when it is restored into Rustkey with other settings, then every setting, list and app equals the backup's, persists across a relaunch, and reaches the engine (Telex/VNI, tone style, Quick settings, Capitalize sentences, learned words, abbreviations).
- **AC-003** Given a backup without some keys and with keys Rustkey doesn't know, when it is restored, then the missing settings keep their values and the unknown keys are ignored.
- **AC-004** Given a file that isn't a valid backup (not JSON, no format, version 0, an unknown value, a refused abbreviation or learned word, a higher version, over 10 MB, unreadable), when it is restored, then it is refused with the matching reason and nothing changes.
- **AC-005** Given Settings → General, then the Backup section, the restore confirmation and both refusals read in English and Vietnamese, and the pane fits without scrolling.
- **AC-006** Given a backup saved, then its file is readable by the user only.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SettingsBackupTests.swift › backupHoldsEverySetting | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/System/SettingsBackup.swift macos/Tests/SettingsBackupTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/settings-backup-tests && rust/target/settings-backup-tests` |
| AC-002 | macos/Tests/SettingsBackupTests.swift › restoreReplacesEverything | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/System/SettingsBackup.swift macos/Tests/SettingsBackupTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/settings-backup-tests && rust/target/settings-backup-tests` |
| AC-003 | macos/Tests/SettingsBackupTests.swift › missingAndUnknownKeys | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/System/SettingsBackup.swift macos/Tests/SettingsBackupTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/settings-backup-tests && rust/target/settings-backup-tests` |
| AC-004 | macos/Tests/SettingsBackupTests.swift › invalidFilesChangeNothing, filesAreReadSafely | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/System/SettingsBackup.swift macos/Tests/SettingsBackupTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/settings-backup-tests && rust/target/settings-backup-tests` |
| AC-005 | macos/Tests/LocalizationTests.swift › vietnameseCopy, englishCopy (the Backup copy); fit by SettingsWindowTests; and by eye in the rendered General pane | `scripts/test-shell.sh` |
| AC-006 | macos/Tests/SettingsBackupTests.swift › savedFileIsPrivate | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/System/SettingsBackup.swift macos/Tests/SettingsBackupTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/settings-backup-tests && rust/target/settings-backup-tests` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (the Backup paragraph, the Settings and Privacy lines, a note that a backup in a synced folder syncs), CHANGELOG, design-system.md (General's sections, the Backup section and its alerts), todo (item 8 done)
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — evidence: the General pane rendered in English and Vietnamese, the Backup section fitting; a backup saved and restored through AppState with real files, then typed through the engine (SettingsBackupTests). The save and open panels themselves weren't driven, so the user tries Back Up… and Restore… before merge

## Must never break

- Settings that aren't restored keep working as before, and the abbreviations import and export are unchanged.
- No network. The backup goes only where the user saves it. Typed text is never logged, and the backup holds only the learned words the user already kept.

## Out of scope

- Restoring Open at login.
- Syncing settings across Macs (iCloud).
- Backing up automatically.

## Review

**What fired:** Code (`macos/Sources/System`, the build scripts) and UI (a Settings section in `macos/Sources/App`). Security didn't fire: risk is low. The backup is a file the user picks in a system panel, it is read only as JSON and never reaches a shell, and nothing goes over the network.

**Round 1.** `sdlc:ui-reviewer` PASS; `sdlc:code-reviewer` FAIL.
- Code H1, fixed: the restore test probes the engine, after the restore and after a relaunch: an added abbreviation expands, a removed one doesn't, a learned word stays, a word learned before the restore types again, and the new tone style applies.
- Code M1, fixed: the backup is written to a new 0600 file beside the target and renamed over it, so it is never readable by others.
- Code M2, raised with the user: constitution § III says learned words are stored under Application Support. A backup the user saves copies them elsewhere, and the README now says a backup in a synced folder syncs.
- Code L1, fixed: a file over 10 MB is refused, and an unreadable one gets its own alert. L2, fixed: version 0 is refused. L3, fixed: the tests remove their folders. F1, fixed: the English confirm copy is tested.
- Code L4 (no message after a restore), accepted: the restored values show in Settings at once. F2 (`encoded()` falls back to empty data), accepted: it can't fail for these types.
- UI M1–M4, fixed: each refusal alert has a short title and a detail line; the buttons have accessibility labels; the Vietnamese partial-restore copy says what failed; an unreadable file isn't called "not a backup". UI L1 and L2, fixed: the Vietnamese newer-version line has a verb, and the footer no longer says "every". UI L4, fixed here: Escape cancels the restore confirmation in Vietnamese too. UI L3 (the abbreviation alerts' "từ tắt"), outside this change.

**Round 2.** `sdlc:code-reviewer` FAIL. Every round-1 fix confirmed, including the POSIX write: errno read at once, the descriptor closed once, the temporary file in the target's folder.
- H1, decided by the user at the review cap ("Fix all, then ship"): the engine probes now cover Quick Telex (`ccos` → chó), Quick consonants (`fas` → phá) and Capitalize sentences (`. Bá`).
- M1, fixed: a test saves over an existing 0644 file (the result is 0600, with no temporary file left) and into a read-only folder (the save throws and leaves nothing).
- M2, not a finding: the test lock is checked against the red runs at Base, which verify passes.
- L1, fixed: a file without read permission is unreadable. L2, fixed: a failed save shows "Rustkey couldn't save the backup" / "Choose another folder and try again." in both languages. L3, fixed: the file is flushed before the rename.
- L4 (a symlinked target is replaced, not followed) and L5 (a crash mid-save leaves a hidden 0600 file), accepted: NSSavePanel resolves links, and the leftover is readable by the user only.
- No third round: the changes after round 2 are tests, a flush and an alert, covered by verify and the full suites.

**Drift:** in Deviations: the test changes from each round, and the backup ACs' direct run command, which lets red at Base build the new test.

**Lessons filed:** none new.
