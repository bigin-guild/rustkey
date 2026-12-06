# Control+Shift is the default language shortcut on a new install

## Why

**Request (verbatim):** "we should set Control + Shift as default shortcut instead of Option + Z". Asked who gets it, the user chose "New installs only": current users keep Option+Z.

A tap of Control and Shift is the language switch Unikey users already know, and it types no character, so it can't clash with an app's Option shortcuts. The switch shortcut is prd.md § 6.1.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A new install is one whose Rustkey settings domain holds no `rustkey.` key at launch: it gets the Control+Shift tap | A version or "first launch" flag | Every earlier version writes `rustkey.` keys once it has run (`rustkey.loginItemOffered` at the first launch, the modes and settings as they change); a flag would be missing on every existing install too |
| An existing install with no stored shortcut keeps Option+Z, the default it has had | Switching everyone not customised | The user chose new installs only |
| Both are saved at launch (`rustkey.shortcut.keycode` and `.modifiers`) | Leaving the default unsaved | A later change of default can then never move anyone's shortcut |
| A stored shortcut that can't be read still falls back to Option+Z | | Only an existing install stores one |

## Acceptance criteria

- **AC-001** Given a new install (no `rustkey.` settings), when Rustkey starts, then the language shortcut is a Control+Shift tap (and Globe), and it is saved.
- **AC-002** Given an existing install that never changed its shortcut, when Rustkey starts, then the shortcut stays Option+Z, and it is saved.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/ShortcutSettingsTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Tests/ShortcutSettingsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/shortcut-settings-tests && rust/target/shortcut-settings-tests` |
| AC-002 | macos/Tests/ShortcutSettingsTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Tests/ShortcutSettingsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/shortcut-settings-tests && rust/target/shortcut-settings-tests` |

## Must never break

- A shortcut the user chose, or turned off, stays as it is.
- Globe stays on by default.
- A backup restores its shortcut as before.

## Out of scope

- Changing an existing install's shortcut.
- The website's copy: it changes with the release that ships this, since the site deploys on merge (todo).

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (the menu paragraph and Settings), design-system.md (the menu hint), CHANGELOG, todo (the website copy waits for the release)
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: the default applies only to a first launch with no settings; ShortcutSettingsTests runs AppState on a fresh and an existing settings store and checks the shortcut and what is saved, and the UI review read the hint and Shortcuts tab a new user sees

## Review

**What fired:** UI (`macos/Sources/**`). Code and security didn't: no public surface changed, and risk is low.

**Round 1.** `sdlc:ui-reviewer` FAIL — M1:
- M1, fixed: the website copy would have gone live with this merge, while the offered 0.4.1 starts with Option+Z. It's removed and ticketed for the next release's website PR.
- M2, ticketed with it: the custom-shortcut card's example keys become ⌃⇧.
- The README low, fixed: rewrapped, and no longer names a version.

**Round 2.** `sdlc:ui-reviewer` PASS. L1–L3, fixed: the README paragraph is rewrapped, says "an install that ran an earlier version", and the Shortcuts line says the Control+Shift tap is a new install's default.

**Lessons filed:** none.
