# Learned words: the latest choice wins across tone styles and input methods

## Why

**Request (verbatim):** "đi lần lượt từng mục đi", for the todo item "Learned words across settings: Add and Keep as drop the other entry for a word only when the keys render it in the current tone style and input method, so keys learned under Telex can stay beside a word kept under VNI and still win; render in both styles and methods through the FFI" (review CR-7/CR-10 of 2026-12-09-m-keep-vietnamese-words).

The learned list holds keys (stay as typed) and words with marks (keep their rendering), and the latest choice wins (2026-12-09-m-keep-vietnamese-words). Today Add and Keep as compare in the current tone style and method only. Learn `eer` under Telex, switch to VNI and Keep as `ể`: the keys stay, and back in Telex `eer` still types `eer`, the older choice. Keep `hòa` in the old style, switch to the new style and Add `hoaf`: `hòa` stays beside the keys.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A new FFI predicate `vietkey_keys_type(keys, word)`: 1 when the keys type the word in either tone style and either input method, with the current Quick settings | Returning four renderings to Swift; a render with style and method arguments | One call per entry and nothing for Swift to compare; matching stays in Rust beside `render` |
| Add drops every kept word its keys type in any of the four; Keep as drops every learned key sequence that types the word in any of the four | Only the current settings (today) | Learned keys match at word end whatever the style or method, so a pair that is only a conflict in the other settings is still the older choice winning there |
| The FFI keeps the four renderings of the last key sequence it checked, with the Quick settings they were made under | Rendering four times per kept word; one call that scans the list in Rust | A second Escape learns on the key path: 1,000 kept words took 4.35 ms, 0.05 ms with the cache (code review M-1); the list stays in Swift |
| Quick Telex and Quick consonants stay at their current values | All of their combinations too | The todo names style and method; Quick settings change consonants, not the marks a kept word is matched by |

## Acceptance criteria

- **AC-001** — `vietkey_keys_type` is true when the keys type the word in the old or new tone style under Telex or VNI, false otherwise, and false for NULL or invalid UTF-8; it leaves the typing state as it was.
- **AC-002** — Keep as drops learned keys that type the word under another input method or tone style: `eer` learned under Telex, then Keep as `ể` under VNI, leaves only `ể`, and back in Telex `eer` types `ể`.
- **AC-003** — Add drops a kept word its keys type under another tone style or input method: `hòa` kept in the old style, then Add `hoaf` in the new style, leaves only `hoaf`; `ể` kept, then Add `eer` under VNI, leaves only `eer`.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | rust/ffi/tests/learned_marked_review.rs › keys_type_a_word_in_any_style_or_method | `cargo test --manifest-path rust/ffi/Cargo.toml --test learned_marked_review` |
| AC-002 | macos/Tests/LearnedWordsTests.swift › acrossSettingsFailures | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/learned-words-tests && rust/target/learned-words-tests` |
| AC-003 | macos/Tests/LearnedWordsTests.swift › acrossSettingsFailures | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/LearnedWordsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/learned-words-tests && rust/target/learned-words-tests` |

## Must never break

- Within one style and method, the latest choice wins as today (LearnedWordsTests › keepShownFailures).
- Keys with no marks in any setting never drop a kept word; a kept word drops only keys that type it.
- Typing a key never runs the predicate; Add on a second Escape does, and checking keys against 1,000 kept words stays under the 1 ms budget (rust/ffi/tests/performance.rs).

## Out of scope

- Matching at word end, which already accepts a kept word in either tone style.
- Quick Telex and Quick consonants combinations.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG Unreleased (Fixed), todo.md (item closed, M-2 ticketed); the README doesn't describe how Add and Keep as replace entries; no data flow changed
- [x] The change's record links the PRD section it implements — n/a: refines the learned list of prd § 6.1 through 2026-12-09-m-keep-vietnamese-words, which Why names
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: the pairs need switching input method and tone style between Add and Keep as; LearnedWordsTests drives them through AppState with the real FFI, and the ffi suite passes

## Review

**What fired:** Code (Public Surface: the export `vietkey_keys_type`). Security and UI didn't fire (low risk, no `areas.ui` path). Run without asking: low risk.

**Code review (`sdlc:code-reviewer`).** Round 1: **PASS**, no high finding.
- M-1 (unconfirmed): a second Escape learns its keys on the key path, and Add rendered them four times per kept word. The probe measured 4.35 ms for 1,000 kept words, so the FFI now keeps the four renderings of the last keys checked, keyed by the Quick settings. That brings it to 0.05 ms. A timing test (< 1 ms) and a Quick Telex invalidation test were added, and the user accepted the record change (trust anchor).
- M-2 (design note): matching across methods can drop an entry that only conflicts in a method the user never uses (keep `cò`, Add `co2`). It is ticketed in todo.md.
- L-1: added a Swift case: Add `rows` leaves a kept `ể`.
- L-2: no change. Before init, the predicate is false, as intended.
- F-1: the let-else is split.

Round 2: **PASS**. The cache can't go stale (its key covers every input of `render_in`), and the fixes added nothing.

**Lessons filed:** None.
