# Remove Capitalize sentences

## Why

**Request (verbatim):** "rustkey viết hoa ký tự đầu bất kể ở đâu, việc này chỉ nên xảy ra sau dấu câu" (Rustkey capitalizes the first letter wherever it is; that should only happen after punctuation). Asked where it happens and what to do, the user said they had already turned the setting off after finding the problem, and chose: "bỏ luôn tính năng này đi vì os đã có sẵn" (remove the feature, since macOS already has it).

macOS's System Settings → Keyboard → Text Input → "Capitalize words automatically" does the same job, and Rustkey's own rule (a capital after `.`, `!`, `?` and a space, and after any Return) capitalized places the user didn't want, such as after a Return that sent a message. Two features doing one job also fight each other. This undoes [2026-12-05-m-sentence-capitals](2026-12-05-m-sentence-capitals.md), which extended the typing options in prd.md § 7.4.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| Remove the setting, the engine's sentence tracker (`rustkey_engine::sentence`), the FFI export `vietkey_set_capitalize_sentences` and every capital the FFI added (abbreviations, English and Escape restores) | Keeping it but dropping the Return rule | The user chose removal; macOS's setting covers it |
| Keep `vietkey_escaped_keys` | Removing it and learning the restored text again | Escape learning reads it in both the tap and the input method; without a capital it equals the restored keys, so it stays correct and nothing else has to change |
| The stored default `rustkey.capitalizeSentences` is ignored, not deleted | Deleting it at launch | Nothing reads it any more; deleting adds code for no behaviour |
| A settings backup no longer writes `capitalizeSentences`; one that has it still restores, and the key is ignored | Refusing such a file | Backups made by 0.5.x must keep working (unknown keys are already ignored) |
| The tests that only proved the capital are deleted with it (engine `sentence.rs`, FFI `capitalize.rs` and its corpus, the capital cases in `escape_switch.rs`, `learned_marked.rs`, the alloc check, and the Swift capital checks) | Keeping them | They test the removed feature; the user asked for its removal |

## Acceptance criteria

- **AC-001** — Rustkey never capitalizes a word on its own: after `. ` and after Return the next letter comes out as typed, even when an older version stored Capitalize sentences as on.
- **AC-002** — A settings backup no longer contains `capitalizeSentences`, and a backup that has it (from 0.5.x) still restores its other settings without bringing the capital back.
- **AC-003** — Settings → Text has no "Formatting" section and no "Capitalize sentences" toggle, in English and Vietnamese.
- **AC-004** — README, design-system.md, the input-method gotcha and CHANGELOG no longer describe the feature; CHANGELOG says it was removed and points to macOS's setting.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/NoSentenceCapitalTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/NoSentenceCapitalTests.swift -L rust/target/release -lrustkey_ffi -o .sdlc/.work/no-sentence-capital-tests && .sdlc/.work/no-sentence-capital-tests` |
| AC-002 | macos/Tests/SettingsBackupTests.swift › main | `mkdir -p .sdlc/.work && cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/System/SettingsBackup.swift macos/Tests/SettingsBackupTests.swift -L rust/target/release -lrustkey_ffi -o .sdlc/.work/settings-backup-tests && .sdlc/.work/settings-backup-tests` |
| AC-003 | manual | A removed view has no state a test can read; checked by opening Settings → Text in both languages |
| AC-004 | manual | Documents are checked by reading them |

## Must never break

- Escape still restores the typed keys and learns them, in the tap and in the input method.
- Abbreviations, English restores and learned words behave as they did with the setting off (every existing corpus and FFI test).
- A settings backup from any 0.5.x version still restores.
- The key-decision path stays inside its latency budget, and a word's letter keys allocate nothing (`rust/ffi/tests/performance.rs`, `rust/bench` `engine_allocs`).

## Out of scope

- The website (`site/`) describes the released app: its "Sentence capitals" feature item goes with the next release (todo.md).
- Deleting the stale `rustkey.capitalizeSentences` value from the user's defaults.
- Changing macOS's own auto-capitalization.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README.md, docs/sdlc/design-system.md, knowledge/gotchas/input-method-word-ends.md, knowledge/index.md, CHANGELOG.md (Unreleased → Removed), docs/sdlc/todo.md (site item)
- [x] The change's record links the PRD section it implements — ## Why: undoes 2026-12-05-m-sentence-capitals, which extended prd.md § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — Settings → Text rendered from the built sources: only "Dictionary" remains; typing after `. ` and Return checked through the C ABI by NoSentenceCapitalTests with the old setting stored as on

## Review

**What fired:** Code (`## Public Surface` names the removed export `vietkey_set_capitalize_sentences`) and UI (the diff touches `macos/Sources/**`). Security didn't fire: low risk, no sensitive paths. Both ran without asking (low risk).

**Code review round 1 (built-in `code-review high`): PASS**, no findings.

**UI review round 1 (`sdlc:ui-reviewer`): PASS.** Medium fixed: design-system.md still said the Text tab holds two sections. Low: the render showed the pane alone, not the window fitting the shorter tab; the window sizes to the pane's fitting height as for every tab, and SettingsWindowTests passes.

**AC-003 (manual):** checked on the render (Vietnamese); the English labels came from the removed SwiftUI literals, so neither language has the section.

**Lessons filed:** none.
