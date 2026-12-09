# Learned words with marks stay as shown

## Why

**Request (verbatim):** "ể là một từ sai chính tả nhưng lại là từ mà mình muốn viết, nên mình không muốn nó chuyển thành eer, cần thêm 1 custom dict người dùng tự định nghĩa" — then: "nhưng không thể nhập vào vì kết thúc là sẽ bị đổi thành eer".

Typing `eer` shows `ể`, and at word end Rustkey gives back `eer`: `ể` is missing from the syllable list (`rust/engine/data/vietnamese_syllables.txt`), and `eer` is in the English dictionary, so the restore in `Engine::end_word_with` fires. The user wants their own list of words Rustkey leaves as shown. They can't type `ể` into a Settings field to add it either, because the same restore runs there.

**The user's words:** scope: only the user's own list, the built-in syllable list stays as it is. Where: inside Learned Words, not a second list. How to enter a word: type its keys (`eer`) in Learned Words → Edit… and press a new "Keep as ể" button.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| One list: a learned word with marks keeps its rendering; one without keeps the keys, as today | a second list, file, backup field and Settings tab | the user chose it; both mean "Rustkey leaves this word alone at word end" |
| A rendering matches only entries that hold a non-ASCII letter | matching every entry against the rendering | an unmarked entry already means "keep the keys"; matching it against a rendering (`ww` shows `w`) would change today's behaviour |
| The engine renders the keys for the button (`vietkey_render_keys`), with the current method, tone style and Quick settings | rendering in Swift | constitution §I: no transform logic in the shell |
| Matching is exact, like learned keys today: `ể` keeps `ể`, not `Ể` typed with Shift | case-folded matching | same rule as the existing list; a sentence capital is display only, so `ể` at a sentence start still matches and shows `Ể` |
| Entries are stored in NFC | storing what the field holds | the engine renders precomposed letters, so a decomposed paste would never match |
| Add still refuses a word with marks; Keep as takes either keys or a word that already has marks | Add accepting marked words | review round 1: Rustkey types in its own Settings field, so `rows` shows `rớ` there and Add would keep `rớ` silently; `eer` shows `ể`, which Keep as must take as it is |
| The latest choice wins: keeping `ể` drops learned keys `eer`, learning `eer` drops a kept `ể` | both entries, keys always winning | review round 1 CR-2: Keep as silently did nothing when the keys were learned before |
| A kept word matches its rendering in either tone style, and a shortcut on its keys still expands | exact match only; skipping every word-end rule | review round 1 CR-3, CR-4 |

**Proposals not asked for:** None.

## Acceptance criteria

- **AC-001** Given `ể` is a learned word, when `eer` is typed and then Space, the field shows `ể ` (not `eer `).
- **AC-002** Given `ể` is a learned word, other words behave as before: `more` still ends as `more`, a learned `rows` still ends as `rows`, and `eer` ends as `eer` once the word is removed; a kept word still matches after the tone style changes, and a shortcut on its keys still expands.
- **AC-003** Given `ể` is a learned word and Capitalize sentences is on, `eer` typed at a sentence start ends as `Ể`.
- **AC-004** `vietkey_render_keys` returns the word the keys type with the current settings: `eer` → `ể` in Telex, `e63` → `ể` in VNI; null or invalid UTF-8 returns null.
- **AC-005** Keep as takes a word that already has marks (`ể` shown in the field, or pasted decomposed), saves it as `ể` in `learned_words.txt` and it keeps its rendering at word end; Add still refuses a word with marks.
- **AC-006** "Keep as" adds the word the typed keys show (`eer` → `ể`), refuses keys that show no marks (`abc`), leaving the list and file unchanged, and replaces the keys `eer` if they were learned (and learning `eer` replaces a kept `ể`).
- **AC-007** The sheet's copy says how both buttons work, the button reads "Keep as ể" / "Giữ dạng ể", and each refusal names its reason (not one word, no marks, not saved), in English and Vietnamese.
- **AC-008** End to end: in TextEdit, add `ể` through "Keep as", then type `eer ` and see `ể `; the same in Chrome with the Rustkey input source.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/ffi/tests/learned_marked.rs › a_learned_word_with_marks_keeps_its_rendering | `cargo test --manifest-path rust/ffi/Cargo.toml --test learned_marked` |
| AC-002 | rust/ffi/tests/learned_marked.rs › a_learned_word_with_marks_changes_no_other_word | `cargo test --manifest-path rust/ffi/Cargo.toml --test learned_marked` |
| AC-002 | rust/ffi/tests/learned_marked_review.rs › a_kept_word_still_matches_after_the_tone_style_changes, a_kept_word_leaves_a_shortcut_on_its_keys_expanding | `cargo test --manifest-path rust/ffi/Cargo.toml --test learned_marked_review` |
| AC-003 | rust/ffi/tests/learned_marked.rs › a_learned_word_with_marks_keeps_the_sentence_capital | `cargo test --manifest-path rust/ffi/Cargo.toml --test learned_marked` |
| AC-004 | rust/ffi/tests/learned_marked.rs › render_keys_gives_the_word_the_keys_type | `cargo test --manifest-path rust/ffi/Cargo.toml --test learned_marked` |
| AC-005 | macos/Tests/LearnedWordsTests.swift › markedWordFailures | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/learned-words-tests && rust/target/learned-words-tests` |
| AC-006 | macos/Tests/LearnedWordsTests.swift › keepShownFailures | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/learned-words-tests && rust/target/learned-words-tests` |
| AC-007 | macos/Tests/LocalizationTests.swift › vietnameseCopy, englishCopy | `sh scripts/test-localization.sh vi && sh scripts/test-localization.sh en && sh scripts/test-localization.sh coverage` |
| AC-008 | manual | needs the real event tap and the installed input method (knowledge/gotchas/testing-the-event-tap.md) |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (Settings list, English words, privacy line), CHANGELOG, design-system.md; no new data flow
- [x] The change's record links the PRD section it implements — prd.md § 6 (6.1), linked below
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the user tried AC-008 in Rustkey.app (Learned Words → Keep as, then TextEdit) and confirmed it works, 2026-12-09

PRD: [§ 6 Auto-restore tiếng Anh](../prd.md#6-auto-restore-tiếng-anh) (learned words, § 6.1).

## Must never break

- A learned word without marks still ends as the keys typed (`rows`), and Escape twice still learns one.
- A learned word affects only the word it was learned from (constitution §VI).
- Learned words stay local: the file under `~/Library/Application Support/Rustkey`, the backup, nothing sent (constitution §III).
- The key-decision path stays under 1 ms with learned words (`rust/ffi/tests/performance.rs`).

## Failure modes

- A decomposed paste (`e` + combining marks) → stored NFC, AC-005.
- The input method process reads the same file and applies the same FFI rule → AC-008.
- A backup made before this change restores unchanged; one with marked words restores them (the backup already accepts any one-word entry).

## Out of scope

- Adding `ể` to the built-in syllable list (the user chose only the personal list).
- Case-folded matching (`Ể` typed with Shift).
- Learning a word with marks by a gesture while typing (Escape after a restore).

## Review

- **Recommended and chosen:** code and UI, because `## Public Surface` adds `vietkey_render_keys` and the diff touches `areas.ui` (`macos/Sources/**`); chosen by the trigger list (low risk, not asked). Round 3 granted by the user at the review cap.
- **Verdicts:** code → `.sdlc/.work/findings/2026-12-09-m-keep-vietnamese-words/code-reviewer-r1.md` (built-in `code-review`, rated here) FAIL — CR-1, CR-2, CR-3, CR-4, CR-5; `code-reviewer-r2.md` FAIL — CR-6; `code-reviewer-r3.md` PASS. UI → `ui-reviewer-r1.md` FAIL — UI-1; `ui-reviewer-r2.md` PASS.
- **Fixed:**
  - CR-1 / UI-1 (high): Keep as refused the marked word Rustkey itself shows in the Settings field and named the wrong reason; `shownForm` takes a marked word as it is, refusals name their reason (`keepShownFailures`, `vietnameseCopy`/`englishCopy`).
  - CR-5 (high): Add learned `rớ` when the user typed `rows` in the field; Add refuses marked words again and points to Keep as (`manualAddFailures`).
  - CR-6 (high, round 2) and CR-2: the latest choice wins in every case; keeping a word drops every learned key sequence that types it, learning keys drops the word they show (`keepShownFailures` › conflict, shownConflict).
  - CR-3: a kept word matches its rendering in either tone style (`learned_marked_review.rs` › a_kept_word_still_matches_after_the_tone_style_changes).
  - CR-4: a shortcut on a kept word's keys still expands (`learned_marked_review.rs` › a_kept_word_leaves_a_shortcut_on_its_keys_expanding).
  - UI-2 (field squeezed), UI-3 and UI-11 (caption), UI-4 (design system), UI-8 (Return on a marked word), UI-9 (help on the truncated button), UI-10, CR-9 (Return after Rustkey's own word end turned `ể` back into `eer` keeps `ể`: `returnKeeps`, `keepShownFailures` › onReturn), CR-11 (quoted button names).
- **Tickets:** UI-5 (Keep as stays enabled for keys with no marks; kept for the spoken refusal), UI-7 (Keep as reachable by Tab only when Return adds), CR-7 and CR-10 (Add and Keep as render the other entry only in the current tone style and method, so a cross-settings pair can stay listed; typing is right while learned keys win), CR-8 (performance.rs does not time a list holding a marked word; the extra work is one rendering per word end only when a marked entry exists). Filed in `docs/sdlc/todo.md`.
- **Drift and manual checks:**
  - Deviations: AC-005 and AC-007 reworded after round 1 (Add keeps refusing marked words, Keep as takes them; the user accepted the change at the trust anchor); `rust/ffi/tests/learned_marked_review.rs` added; `scripts/test-learned-words.sh` dropped for an inline command; `test-change` lines for `LearnedWordsTests.swift` and `LocalizationTests.swift` after rounds 1–3, each re-run red at Base.
  - `make test-shell`: every suite passes but `package` (Developer ID signing): this Mac has no Developer ID Application identity; `scripts/package.sh` is untouched.
  - AC-008 (manual): tried by the user in the built Rustkey.app (Keep as in the Learned Words sheet, then `eer ` in TextEdit stays `ể `); confirmed 2026-12-09.
- **Lessons filed:** `docs/sdlc/recurring-defects.md` (a Settings field that forgets Rustkey types in it; two entries for one word where the older one wins).

