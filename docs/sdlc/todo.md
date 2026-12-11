# Todo

## Open

Competitor gap list, user-approved 2026-12-05: every item is built except the address-bar letter drops, which wait on the user.

- [ ] Teams: a tone key sometimes lands at the start of the word (`minissforum` came out `sminisforum`, also with r and j). The engine's replies are right, so the field gets the backspaces and text out of order; reproduce in Teams (`com.microsoft.teams2`, plain injection), then try select-and-retype as for Chrome. Why it waits: needs a test in Teams that sends nothing to anyone (2026-12-07)
- [ ] Website FAQ "update" answer (`site/index.html`, the visible `<dd>` in vi and en and the JSON-LD `text`): say "Update Now" updates both a DMG and a Homebrew copy; drop "Update in Terminal" / "Cập nhật trong Terminal" and "download and drag over". Why it waits: the site describes the released app, so it changes with the release that ships the one Update button; docs/sdlc/changes/2026-12-11-m-one-update-button.md (2026-12-11)
- [ ] The menu bar mark reads Secure Input the moment Rustkey's menu closes (`TypingBlockMonitor.menuClosed`), maybe before Terminal's Secure Keyboard Entry takes it back, so the `!` could blink off for about a second; check on a real Mac with Secure Keyboard Entry on, and if it blinks, leave the read to the next tick. Why it waits: not seen yet and not a regression, UI review L2 of 2026-12-11-m-idle-wakeups (2026-12-11)
- [ ] Letters dropped in Safari, Arc and Raycast address bars (Spotlight is fixed). Why it waits: the user tests which apps misbehave, since synthetic keys skip the tap (2026-12-05)
- [x] Idle wakeups, first step: the two one-second timers share one, with tolerance ([record](changes/2026-12-11-m-idle-wakeups.md)); waking only on events was set aside by the user's choice (2026-12-11). Was: Rustkey wakes ~120 times a minute idle on the Intel run (EVKey ~73, built-in Telex ~7) and spends 12.5 ms CPU a minute; find the timers (likely the one-second tap watchdog and the input-source poll) and wake only on events. Why it waits: found in the Intel benchmark (docs/benchmarks.md), not yet profiled (2026-12-06)
- [x] Keystroke latency tail, explained: it is all replacement keys, one posted event per changed letter (~4–5 ms each); kept by the user's choice, see knowledge/gotchas/replacement-latency.md (2026-12-11). Was: p99 25 ms and p90 16 ms against built-in Telex's 12 and 9 on the Intel run, though Rustkey's p50 (4.9 ms) is lowest; see which injection step (select-and-retype, pacing) makes the tail. Why it waits: found in the Intel benchmark, measured on Rustkey 0.2.0 (2026-12-06)
- [ ] A refused Add in the Abbreviations sheet doesn't beep, while the Learned Words sheet and the shortcut recorder do; decide whether every refusal there beeps and say so in design-system.md. Why it waits: predates the change, UI review L3 of 2026-12-07-s-refusal-announcement (2026-12-07)
- [ ] Settings → General: a button "Add the Rustkey input source…" that opens Keyboard → Text Input → Edit…, with one line on why (macOS lists the source only after the user adds it or logs out). Why it waits: new UI, left out of 2026-12-08-l-chromium-input-method by the user's choice (2026-12-08)
- [ ] `LoginItemCopy.footer` returns its routine line ("Starts Rustkey when you log in…") that General no longer shows, beside `needsAction` that repeats its cases; make `footer` return `String?` and drop both. Why it waits: not a bug, UI review UI-4 of 2026-12-09-m-settings-layout (2026-12-09)
- [ ] Learned words across settings: Add and Keep as drop the other entry for a word only when the keys render it in the current tone style and input method, so keys learned under Telex can stay beside a word kept under VNI and still win; render in both styles and methods through the FFI. Why it waits: rare, review CR-7/CR-10 of 2026-12-09-m-keep-vietnamese-words (2026-12-09)
- [ ] `UpdateInstall.runningTeam()` calls `SecCodeCheckValidity` without `kSecCSDoNotValidateResources`, so opening the menu while an update is on offer may hash the whole bundle on the main thread, where the tap's run-loop source lives; measure, then pass the flag or work it out off the main thread. Why it waits: code this change didn't touch, found by a code review of aeee9b2 (2026-12-10)
- [ ] Learned Words sheet: Keep as stays enabled for keys that show no marks (UI-5), and is reachable only by Tab when Return adds (UI-7); performance.rs doesn't time a list holding a marked word (CR-8). Why it waits: not bugs, review of 2026-12-09-m-keep-vietnamese-words (2026-12-09)
- [ ] Input method in Chrome: a first key that is itself replaced right after Select All (a sentence capital, Quick consonants' `f` → `ph`) inserts at the caret Chrome reported before Select All, not over the selection; try `replacementRange` (NSNotFound, 0) for that key and check it in Chrome. Why it waits: out of scope of 2026-12-10-s-select-all-word, not yet seen by a user (2026-12-10)
- [ ] Re-run the Intel app benchmark with Rustkey 0.3.0 or later: the published app numbers are from 0.2.0, before the faster engine. Why it waits: needs the Intel Mac (2026-12-06)
- [x] Release Rustkey 0.5.1 so the About pane's "Copy Command" and "Update in Terminal" buttons (#95) ship, which the website FAQ already mentions; then push the cask to the tap and bump the website's `softwareVersion`, `nav__ver` and OG images, as in #94. Why it waits: signing and notarizing need the Developer ID certificate on the Mac mini (knowledge/runbooks/release.md) (2026-12-09)

## Done

- [x] Open the released 0.5.5 `Rustkey.dmg` in Finder and check the window by eye (background, arrow, where the two icons sit, the volume icon), then tick that Definition of Done item in the record. Why it waits: the file checks passed, but the window has only been checked through files, never opened; docs/sdlc/changes/2026-12-10-s-styled-dmg.md, #123 (2026-12-10) (done 2026-12-10)
- [x] Record the Wikimedia Commons source URL and licence of the Đông Sơn drum image in `macos/Assets/dmg-background.tiff` and `site/assets/dong-son.png`. Why it waits: #122 says CC0 / public domain but names no file, and the source can't be guessed; docs/sdlc/changes/2026-12-10-s-styled-dmg.md (2026-12-10) (done 2026-12-10)
- [x] Learned Words and Abbreviations sheets: VoiceOver doesn't announce why an entry was refused, only the beep; post an announcement when the line under the fields changes. Why it waits: it predates the marks change and covers every refusal (UI review L3, 2026-12-06-s-learned-word-marks) (2026-12-06) (done 2026-12-07)
- [x] Allocation checks: `rust/bench` tests (`engine_allocs`) run in neither CI nor the configured `test` command; add an engine test that `capitalize_first_into` replaces what `out` held, check `capped`'s capacity after a long capitalized word, and rename the `capped` field or the `State::capped` method, which share a name. Why it waits: nits from the code review run on 2026-12-07-s-capitalize-no-alloc, after it merged (2026-12-07) (done 2026-12-07)
- [x] After a Backspace inside a word, the next letter key allocates: the Backspace arm sets `state.shown = word`, dropping the kept buffer; clear and push into it instead, and have `engine_allocs` type a Backspace. Why it waits: predates the change, found by the code review run on 2026-12-07-s-capitalize-no-alloc (2026-12-07) (done 2026-12-07)

- [x] With "Escape gives back the typed keys" off, Escape with Cmd, Option or Control held, in English mode or under Secure Input keeps a pending sentence capital; with it on, those cancel it. Plain Escape behaves the same both ways. Why it waits: low, from code review F2-1 of 2026-12-06-m-escape-learns-twice (2026-12-06) (done 2026-12-07)
- [x] With Capitalize sentences on, the FFI builds a new String on each letter of a sentence's first word (`capitalize_first`); capitalize into a reused buffer. Why it waits: it predates engine speed part two, which covers the default settings (code review, 2026-12-06-m-faster-engine-2) (2026-12-06) (done 2026-12-07)
- [x] The engine's rendered word and raw keys keep the size of the longest word ever typed (tens of KB after a long paste); shrink them where the word is cleared, as `Word::clear` does for its letters. Why it waits: a ticket from code review CR2-1 of 2026-12-06-m-faster-engine-2 (2026-12-06) (done 2026-12-07)
- [x] The website names the Control+Shift tap as the default switch, with 0.4.2 (2026-12-06)
- [x] Escape learns a word only on the second roll-back, and Settings can turn Escape's roll-back off ([record](changes/2026-12-06-m-escape-learns-twice.md)) (2026-12-06)
- [x] Vietnamese in Spotlight: the text goes to the app with the keyboard, by select-and-retype ([record](changes/2026-12-06-s-spotlight-key-focus.md)) (2026-12-06)
- [x] Engine speed, part two: no allocation on a letter key; about 60 ns per key on the M4 ([record](changes/2026-12-06-m-faster-engine-2.md)) (2026-12-06)
- [x] The English-list triage test uses the real-syllable check; 21 allow-list entries it made redundant are gone, and a stale entry now fails the test (L2) (2026-12-06)
- [x] Abbreviations: an expansion refused for a line break says so (CR3-3) ([record](changes/2026-12-06-s-abbreviation-line-break.md)) (2026-12-06)
- [x] Abbreviations: a failed save while abbreviations.tsv is unreadable says both problems (CR3-2) ([record](changes/2026-12-06-s-abbreviation-save-unreadable.md)) (2026-12-06)
- [x] Settings' learned-word Add refuses a word with Vietnamese marks and says why ([record](changes/2026-12-06-s-learned-word-marks.md)) (2026-12-06)
- [x] Opt-in daily update check, off by default; constitution § III v1.5.0 ([record](changes/2026-12-06-m-daily-update-check.md)) (2026-12-06)
- [x] Back up and restore settings to and from a file ([record](changes/2026-12-06-m-settings-backup.md)) (2026-12-06)
- [x] Pass keys through, and show it in the menu, while a Chinese, Japanese or Korean input method is active ([record](changes/2026-12-06-m-cjk-pass-through.md)) (2026-12-06)
- [x] Simple Telex, where `w` is a plain letter: already how Rustkey's Telex types (`w` stays w, `uw` → ư); README § Simple Telex (2026-12-06)
- [x] Quick start and end consonants (f→ph, j→gi, w→qu; g→ng, h→nh, k→ch), off by default ([record](changes/2026-12-06-m-quick-consonants.md)) (2026-12-06)
- [x] Quick Telex (cc→ch, gg→gi, kk→kh, nn→ng, pp→ph, qq→qu, tt→th), off by default ([record](changes/2026-12-06-m-quick-telex.md)) (2026-12-06)
- [x] View and edit learned words in Settings, prd.md § 7.4 ([record](changes/2026-12-06-m-learned-words-edit.md)) (2026-12-06)
- [x] Restore "more" and every English word whose rendering is no real Vietnamese syllable ([record](changes/2026-12-06-m-real-syllables.md)) (2026-12-06)

- [x] Let the user choose their own language-switch shortcut ([record](changes/2026-12-05-m-custom-shortcut.md)) (2026-12-05)

- [x] Capitalize the first letter after `.`, `!`, `?` or Enter, off by default ([record](changes/2026-12-05-m-sentence-capitals.md)) (2026-12-05)

- [x] User-editable abbreviations: add, edit, and import or export them in Settings ([record](changes/2026-12-05-m-user-abbreviations.md)) (2026-12-05)

- [x] ~~Hold a modifier to type plain letters~~: dropped, since Option, Cmd and Control chords already pass through on macOS (2026-12-05)
