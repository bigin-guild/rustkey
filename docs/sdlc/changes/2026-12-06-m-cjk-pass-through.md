# Pass keys through while a Chinese, Japanese or Korean input method is active

## Why

**Request (verbatim):** "immplement likely worth building list and worth considering list". This is item 7 of docs/sdlc/todo.md: "Pass keys through, and show it in the menu bar, while a Chinese, Japanese or Korean input method is active."

Rustkey's event tap sees each key before the app's input method does. With Pinyin, Kana or 2-Set Korean chosen, Rustkey would turn `aa` into â before the input method composes it, so neither works. OpenKey and EVKey stop typing while one is active (competitor gap list, user-approved 2026-12-05). The menu shows the state like Secure Input: [prd.md § 7.4](../prd.md) (MenuBar) and [§ 8.1](../prd.md).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A key passes through when the current keyboard input source (`TISCopyCurrentKeyboardInputSource`) is an input mode or input method, not a keyboard layout, and its first language is Chinese, Japanese or Korean (`zh`, `ja`, `ko`, `yue`, any script or region) | Every input method, including Apple's Vietnamese one, Hindi transliteration and Ainu | Item 7 names CJK. Other input methods may take Latin keys the way a layout does. The rule can widen later if asked |
| Japanese's alphanumeric modes (Kotoeri `…Roman`, language `en`) keep Rustkey typing | Passing every Kotoeri mode through | In those modes the input method sends letters as typed. macOS lists them as English |
| The source is read again on each key, like the keyboard layout, and its type and languages are cached for each source | Waiting for the input-source-change notification | A menu-bar app gets that notification late or not at all (`CurrentKeyLayout`) |
| A passed-through key ends any word in progress (`vietkey_reset`), so nothing carries over when Rustkey resumes | | A word begun before the switch is not the input method's |
| The language shortcut, the Globe key and learned words are unchanged. Mode stays VI or EN; only typing pauses | Switching the mode to EN | Rustkey types again on its own when the user switches back, as it does after Secure Input |
| The menu shows a disabled item with the `keyboard` symbol: "%@ is active", where %@ is the input method's name from macOS (e.g. "Pinyin – Simplified is active"). Below it is a hint: "Keys pass through. Switch to ABC to type Vietnamese." In Vietnamese: "Đang dùng %@" and "Rustkey tạm không gõ dấu. Hãy chuyển sang ABC để gõ tiếng Việt." The hint names ABC, not "a keyboard layout", so it stays as short as the Secure Input hint and needs no new Vietnamese term It sits where the Secure Input notice goes, and if both apply, the Secure Input notice comes first | Changing the status badge | macOS already shows the input method's own icon in the menu bar beside Rustkey's. A second badge would repeat it, and the badge would need a change notification the app may never get |

## Acceptance criteria

- **AC-001** Given a keyboard input source, when its type is an input mode or input method and its first language is `zh-Hans`, `zh-Hant`, `yue-Hant`, `ja` or `ko`, then Rustkey passes keys through. For a keyboard layout (ABC, French), a Vietnamese input method, or a Kotoeri Roman mode (language `en`), it doesn't.
- **AC-002** Given the real macOS input sources Pinyin – Simplified (`com.apple.inputmethod.SCIM.ITABC`), Kotoeri Romaji Japanese, 2-Set Korean and ABC, then reading each one's type and languages from the system classifies the first three as pass-through and ABC as not.
- **AC-003** Given an active CJK input method, when a key is pressed, then Rustkey passes it through untouched and ends the word in progress. Switching back to a layout types Vietnamese again.
- **AC-004** Given the menu, then the input-method notice appears only while one is active, names it, and shows a hint. It reads in English and Vietnamese.
- **AC-005** Given keys typed on a keyboard layout, then the added check keeps the key latency within its budget.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/KeyLayoutTests.swift › classifiesInputSources (a `_` tag such as `zh_CN` counts too) | `scripts/test-shell.sh` |
| AC-002 | macos/Tests/KeyLayoutTests.swift › readsInputSourcesFromTheSystem | `scripts/test-shell.sh` |
| AC-003 | macos/Tests/KeyLayoutTests.swift › switchingInputSourcesIsNoticed; macos/Tests/KeyProcessorTests.swift › keysPassThroughAnInputMethodAndEndTheWord; and by hand in TextEdit (Pinyin – Simplified composes `nihao`, then ABC types `vieejt` as việt) | `scripts/test-shell.sh` |
| AC-004 | macos/Tests/MenuTests.swift › inputMethodNoticeFailures; LocalizationTests (en and vi titles) | `scripts/test-shell.sh` |
| AC-005 | macos/Tests/KeyLayoutTests.swift › inputMethodCheckStaysWithinTheBudget | `scripts/test-shell.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (§ Chinese, Japanese and Korean input methods, § Simple Telex, the menu line), CHANGELOG, design-system.md (the `keyboard` symbol, the menu item), todo (items 6 and 7 done); no privacy claim changed
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 7.4 and § 8.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — evidence: the branch build typed `vieejt` → việt in TextEdit on ABC with keys posted at the HID level. Switching to Pinyin from a script never reached TextEdit, so the pass-through itself is covered by KeyProcessorTests, and the user tries Pinyin by hand before merge

## Must never break

- Typing on every keyboard layout (ABC, AZERTY, Dvorak) is unchanged.
- The Secure Input notice and its pass-through are unchanged.
- No typed text is logged or stored. Only the input source's type, languages and name are read.

## Out of scope

- Input methods that aren't Chinese, Japanese or Korean.
- Changing the status badge while one is active.
- Simple Telex (item 6) is already how Rustkey types (`w` alone stays w). This PR adds only the README note and closes the todo line.

## Review

**What fired:** Code (the key path in `macos/Sources/Input`) and UI (a menu item in `macos/Sources/App`). Security didn't fire: risk is low, and only the input source's type, languages and name are read.

**Round 1.** `sdlc:ui-reviewer` PASS; `sdlc:code-reviewer` FAIL.
- Code H1, no evidence for the AC-003 hand test: tried, inconclusive (a script can't make TextEdit compose with Pinyin); see round 2.
- Code M1, fixed: `CurrentInputMethod` takes its source reader. Tests cover the switch ABC → Pinyin → ABC and the per-key budget.
- Code L1, fixed: a language tag with `_` (`zh_CN`) counts. L2 (the menu block repeats Secure Input's), accepted: it matches the file.
- Code docs, fixed: the PRD sections are linked.
- UI M1 and M2, fixed: the hint is "Keys pass through. Switch to ABC to type Vietnamese." (vi "Rustkey tạm không gõ dấu. Hãy chuyển sang ABC để gõ tiếng Việt."). It is as short as the Secure Input hint and avoids "bàn phím", which names the Keyboard pane. Its translator comment is "Menu line". UI L1 (`keyboard` is also the Typing tab's symbol), accepted; the design-system line wrap, fixed.

**Round 2.** `sdlc:code-reviewer` FAIL. Every round-1 fix confirmed.
- H1, decided by the user at the review cap ("Add the test, then ship"): `KeyProcessor` takes its input-method reader. KeyProcessorTests shows the key passes through under Pinyin, the word in progress ends, and `ee` types ê again on ABC, without injecting keys. The user tries Pinyin in TextEdit before merge.
- M2 (unconfirmed), accepted: with "Automatically switch to a document's input source", the source macOS reports may lag a click between apps. `CurrentKeyLayout` has always read the same value, and the next key re-reads it.
- M3, accepted: the notice's order is plain in code, and the hand test looks at the menu.
- L3, fixed: the CJK set is `cjk`, not `languages`.
- No third round: the change after round 2 is an init parameter and a test, covered by verify and the full suites.

**Drift:** in Deviations: the vi strings file, the test changes from each round, the new KeyProcessor test and its line in test-shell.sh. `.impeccable/config.json` belongs to the user and is left out of the commit.

**Lessons filed:** none new.
