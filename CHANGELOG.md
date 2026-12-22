# Changelog

Each release's notes. Every change links its record in `docs/sdlc/changes/`.

## Unreleased

### Fixed

- Clear All in Learned Words closes `learned_words.txt` to other users (mode 0600) even when the file was open to them before, as every save already did ([record](docs/sdlc/changes/2026-12-22-s-clear-learned-words-private.md)).
- In browsers (the Rustkey input source): a word whose second Escape couldn't be saved is learned by the next Escape, and turning "Escape gives back the typed keys" off or Clear All forgets the words rolled back once, as everywhere else ([record](docs/sdlc/changes/2026-12-22-s-rollback-memory.md)).
- Website: the try-it box now types what Rustkey types for `passs` (`pass`), for `z` and for a `w` with no vowel before it, which stay letters ([record](docs/sdlc/changes/2026-12-22-s-site-demo-matches-engine.md)).
- In browsers (the Rustkey input source): a word whose second Escape couldn't be saved is learned by the next Escape, and turning "Escape gives back the typed keys" off or Clear All forgets the words rolled back once, as everywhere else ([record](docs/sdlc/changes/2026-12-22-s-rollback-memory.md)).
- Abbreviations typed in capitals keep their `Đ`: `DDL` (VNI `D9L`) ends as `ĐL` and `HDDND` as `HĐND`; before, the word end gave the keys back. It applies to capitals with no vowel, so English abbreviations spelt that way change too (`HDD` → `HĐ`); Escape gives the keys back ([record](docs/sdlc/changes/2026-12-22-s-caps-abbreviations.md)).
- Telex: a third `a`, `e`, `o` or `d` in a row always gives the two plain letters, in any word, as the screen shows while typing: `DDDL` ends as `DDL`, `dddi` as `ddi`, `aaa` as `aa`, `oooh` as `ooh`; before, the word end gave all three keys back unless the shorter spelling was an English word ([record](docs/sdlc/changes/2026-12-22-s-caps-stroke-undo.md)).
- Abbreviations in capitals with one marked vowel keep it when the keys are no English word: `UWCLN` ends as `ƯCLN` and `BCHTUW` as `BCHTƯ`; and capitals with no vowel keep their `Đ` however the two `d` keys were cased ([record](docs/sdlc/changes/2026-12-22-s-word-end-follows-screen.md)).
- Telex: a second `w` that takes a horn or breve off ends as the screen shows unless the keys are an English word (`tuww` → `tuw`, `aww` → `aw`; `powwow` stays); four of a doubled key end as the keys (`aaaa`; before, `aaa`); and a third press typed in mixed case drops the letter the screen dropped (`DDdl` → `Ddl`, `PaSss` → `Pass`) ([record](docs/sdlc/changes/2026-12-22-s-word-end-follows-screen.md)).
- Quick Telex and Quick consonants: a pair undone by its key pressed again ends as the screen shows, so `ccc` ends as `cc`, `tttooi` as `ttôi` and `ww` as `w`; before, the word end gave every key back. English words still come back as typed (`apple`, `agg`, `ff`) ([record](docs/sdlc/changes/2026-12-22-s-quick-undo-as-shown.md)).
- "Update Now" on a Homebrew copy: when the upgrade fails, Terminal now ends with "Rustkey wasn’t updated. The error from Homebrew is above." under Homebrew's error ([record](docs/sdlc/changes/2026-12-20-s-q4-brew-failure-line.md)).
- Abbreviations: if Restore Defaults ever can't read the built-in list, Settings says the list wasn't saved and the previous one is still in use, instead of repeating an older message ([record](docs/sdlc/changes/2026-12-20-s-gh-158-restore-defaults-problem.md)).
- Abbreviations: the same refused Restore Defaults keeps the warning that abbreviations.tsv couldn't be read, even after an earlier save failed ([record](docs/sdlc/changes/2026-12-20-s-q5-restore-defaults-unreadable.md)).

## 0.5.12 — 2026-12-18

### Fixed

- WebKit apps run without a bundle, such as a Tauri app started from `target/debug`: marks no longer vanish (`tieesng` gave `tiêng`). Such an app reports no bundle ID, so Rustkey now recognises it from its executable and waits 15 ms after the backspaces, as it does for bundled WebKit apps ([record](docs/sdlc/changes/2026-12-18-m-unbundled-webkit-typing.md)).

## 0.5.11 — 2026-12-13

### Fixed

- Telex: a vowel repeated after one that reached back for a circumflex takes it off, so `theeme` and `themee` give `theme` and the keys after it are plain letters (`theemes` → `themes`) (`t-h-e-m-e` stays `thêm`, its free-order spelling); before, the screen showed `thême` and the word end gave `theeme` ([record](docs/sdlc/changes/2026-12-13-s-theeme-undoes-circumflex.md)).

## 0.5.10 — 2026-12-13

### Fixed

- Telex: `ass` ends as `as` and `off` as `of`, the tone undone, as the screen showed while typing; before, the word end turned them into `ass` and `off`, so `as` and `of` couldn't be typed. The English `ass` and `off` are typed `asss` and `offf` ([record](docs/sdlc/changes/2026-12-13-s-ass-undo-gives-as.md)).

## 0.5.9 — 2026-12-13

### Fixed

- Apps built on the system WebKit, such as Tauri apps: a mark no longer vanishes (`tieesng` gave `tiêng`). With the Rustkey input source selected, Rustkey types there through the input source, as in Chrome, so the word no longer flickers either. Under another input source it waits 15 ms after the backspaces, since WebKit handled the letter before them; the flicker stays there. Settings' input-source footer names Tauri apps ([record](docs/sdlc/changes/2026-12-13-m-webkit-app-typing.md)).

## 0.5.8 — 2026-12-11

### Changed

- Telex: a later mark replaces the other one on the same vowel, as VNI does: `a` turns `ă` into `â` and `w` turns `â` into `ă` (`tawsta` → `tất`), `o` and `w` do the same for `ô` and `ơ` (`towo` → `tô`). Before, the key stayed a letter and the word ended as the keys typed ([record](docs/sdlc/changes/2026-12-11-m-switch-breve-circumflex.md)).

### Fixed

- Chat short forms keep what you typed at word end: `đc`, `đk`, `đt`, `đh`, `đg` and `ể`, in Telex (`ddc`, `eer`) and VNI (`d9c`, `e63`). Before, they came back as the keys typed ([#99](https://github.com/bigin-guild/rustkey/issues/99), [record](docs/sdlc/changes/2026-12-11-m-gh-99-chat-words.md)).

## 0.5.7 — 2026-12-11

### Removed

- Settings → Text → Capitalize sentences. macOS does the same (System Settings → Keyboard → Text Input → Capitalize words automatically), and Rustkey's rule also capitalized after every Return. A settings backup with the setting still restores; the setting is ignored ([record](docs/sdlc/changes/2026-12-11-m-remove-sentence-capitals.md)).

### Changed

- "Update Now" on a Homebrew copy no longer stops at Homebrew's confirmation prompt, and Terminal's window closes on its own (unless it holds other tabs) once Rustkey is updated and reopened; a failed upgrade leaves the window open on its error ([record](docs/sdlc/changes/2026-12-11-s-brew-update-no-prompt.md)).

## 0.5.6 — 2026-12-11

### Added

- Settings → General shows how to add the Rustkey input source (for Chrome, Cốc Cốc and Edge) until it is added: "Open Keyboard Settings…" and the steps ([record](docs/sdlc/changes/2026-12-11-m-input-source-button.md)).

### Changed

- Rustkey wakes the Mac about half as often while idle: the tap's watchdog and the menu bar's Secure Input and Accessibility check share one timer a second, which macOS may group with other wakeups ([record](docs/sdlc/changes/2026-12-11-m-idle-wakeups.md)).
- One "Update Now" button for every install. When a check finds a newer version, a copy installed from the DMG updates in place as before, and a Homebrew copy opens Terminal, which runs `brew update && brew upgrade --cask rustkey` and reopens Rustkey. The Homebrew footer ("Copy Command", "Update in Terminal") and the Download link beside the button are gone; Download stays only for a copy that can't update itself, or after a failed install ([record](docs/sdlc/changes/2026-12-11-m-one-update-button.md)).

- Abbreviations: a Remove, Import or Restore Defaults that can't be saved beeps, as in Learned Words ([record](docs/sdlc/changes/2026-12-11-s-abbreviation-refusal-beeps.md)).

### Fixed

- Learned Words: Add and Keep as now replace the other entry for a word even when it was learned under another tone style or input method. Before, keys learned under Telex could stay beside a word kept under VNI and win over it ([record](docs/sdlc/changes/2026-12-11-m-learned-words-across-settings.md)).

## 0.5.5 — 2026-12-10

### Changed

- `Rustkey.dmg` opens in a laid-out window: Rustkey on the left, Applications on the right, an arrow between them and "Kéo Rustkey vào Applications để cài đặt" below, over a Đông Sơn drum motif. The disk shows Rustkey's icon ([record](docs/sdlc/changes/2026-12-10-s-styled-dmg.md)).

## 0.5.4 — 2026-12-10

### Added

- A copy installed from the DMG updates itself: when a newer version is found, Settings → General → "Update Now" (or "Update to Rustkey <version>" in the menu) downloads it, checks that macOS confirms it is notarized and signed by the same developer, replaces the app and reopens it. Homebrew installs keep `brew upgrade` ([record](docs/sdlc/changes/2026-12-10-m-one-click-update.md)).
- The menu bar mark shows `!` in place of `VI`/`EN` while Rustkey can't type: the Accessibility permission is missing, or another app holds Secure Input. The menu's Secure Input notice names that app, and when the login window holds it after an unlock, says to lock and unlock the Mac ([record](docs/sdlc/changes/2026-12-10-m-typing-blocked-mark.md)).

### Fixed

- Vietnamese works in open and save panels, such as the New Folder field of a folder chooser: a key that adds a tone mark no longer beeps and leaves the letters as typed. A word typed right after switching apps no longer lands in the app used before ([record](docs/sdlc/changes/2026-12-10-s-open-panel-vietnamese.md)).
- With the Rustkey input source, a word typed over Select All in Chrome, Cốc Cốc or Edge changes again: Cmd+A then `dd` (Telex) or `d9` (VNI) gives `đ`, not `dd` ([record](docs/sdlc/changes/2026-12-10-s-select-all-word.md)).
- A third vowel that undoes a circumflex no longer comes back at the end of an English word: `beeep` shows `beep` and stays `beep` after Space, instead of becoming `beeep` ([record](docs/sdlc/changes/2026-12-10-s-triple-vowel-restore.md)).
- Escape in Spotlight and in open and save panels closes them and leaves the word alone: closing Spotlight twice after `việt` no longer turns it into `vieejt` and teaches it ([record](docs/sdlc/changes/2026-12-10-s-escape-closes-spotlight.md)).

## 0.5.3 — 2026-12-10

### Fixed

- With the Rustkey input source, a word Rustkey changes in Chrome's, Cốc Cốc's or Edge's address bar no longer keeps the browser's suggestion as text: `rus` + `t` no longer becomes `rútstkey.bigin.vn`, and Return opens what is shown ([record](docs/sdlc/changes/2026-12-10-s-replace-browser-suggestion.md)).

## 0.5.2 — 2026-12-09

### Fixed

- A shortcut no longer expands inside a domain, path or email address: `google.vn` typed in an address bar stays `google.vn` instead of `google.Việt Nam` ([record](docs/sdlc/changes/2026-12-09-s-no-shortcut-in-names.md)).
- A shortcut before `.`, `/`, `@` and the like waits for the next key: `vn.com` stays `vn.com`, while `vn.` then Space still gives `Việt Nam.` ([record](docs/sdlc/changes/2026-12-09-s-defer-shortcut-before-joiner.md)).
- `=`, `&`, `?` and `#` count as part of a name too, so a shortcut in a URL query string (`?lang=vn&x=1`) or a hashtag (`#vn`) stays as typed ([record](docs/sdlc/changes/2026-12-09-s-url-query-joiners.md)).

## 0.5.1 — 2026-12-09

### Changed

- Settings opens on Typing, which holds the default language, remembered apps and the input method, with a short example under each option. "Escape gives back the typed keys" is now on Shortcuts. A new Text tab holds abbreviations, learned words (Clear All… is in its Edit sheet and asks first) and Capitalize sentences. Update checks moved from About to General, and the window is a little wider ([record](docs/sdlc/changes/2026-12-09-m-settings-layout.md)).

### Added

- The menu bar menu switches between Telex and VNI, with a check mark on the current method ([record](docs/sdlc/changes/2026-12-09-s-menu-input-method.md)).
- Learned words can keep a Vietnamese word as shown: in Settings → Text → Learned words → Edit…, type the keys (`eer`) or paste the word and press "Keep as ể", and Rustkey no longer turns it back into keys when it ends ([record](docs/sdlc/changes/2026-12-09-m-keep-vietnamese-words.md)).

## 0.5.0 — 2026-12-09

### Added

- An optional Rustkey input source: with it selected, typing in Chrome, Cốc Cốc and Edge replaces letters in one step, so the selection no longer flashes. Add it in System Settings → Keyboard → Text Input → Edit…; everything else works as before ([record](docs/sdlc/changes/2026-12-08-l-chromium-input-method.md)).

### Changed

- Without the Rustkey input source, Chrome, Cốc Cốc and Edge select only the letters that change instead of the whole word, so a flash, when Chrome shows one, covers those letters ([record](docs/sdlc/changes/2026-12-08-l-chromium-input-method.md)).

## 0.4.7 — 2026-12-07

### Fixed

- An abbreviation whose expansion is saved in decomposed Unicode (an accent stored apart from its letter) no longer sends the accent on its own in Terminal, Cursor or Adobe apps: a shortened replacement always starts on a whole character ([record](docs/sdlc/changes/2026-12-07-s-decomposed-tail.md)).

## 0.4.6 — 2026-12-07

### Changed

- A tone, mark, Escape, Backspace or restored English word now retypes only the letters from the first one that changed, so the caret no longer jumps back to the start of the word (Chrome, Cốc Cốc, Edge and Spotlight still retype the whole word) ([record](docs/sdlc/changes/2026-12-07-m-smooth-caret.md)).

## 0.4.5 — 2026-12-07

### Fixed

- Huyền, hỏi or ngã typed on a syllable ending in c, ch, p or t, which Vietnamese can't spell, is now typed as a plain key: VNI `EC2` shows EC2 instead of ÈC, and Telex `ECF` shows ECF ([record](docs/sdlc/changes/2026-12-07-s-stop-final-tones.md)).

## 0.4.4 — 2026-12-07

### Changed

- A tone key pressed twice to type its letter (`ss`, `rr`, `jj`; VNI `11`) now keeps the rest of the word as typed until a Backspace: `minissforum` types `minisforum` instead of `minisoủm` ([record](docs/sdlc/changes/2026-12-07-m-undo-keeps-english.md)).

## 0.4.3 — 2026-12-07

### Fixed

- VoiceOver now says why the Learned Words or Abbreviations sheet refused an entry, a removal or an import, instead of only beeping ([record](docs/sdlc/changes/2026-12-07-s-refusal-announcement.md)).
- A very long word, such as a held key or a pasted URL, no longer keeps its memory after it ends ([record](docs/sdlc/changes/2026-12-07-s-long-word-memory.md)).
- With Capitalize sentences on, typing a sentence's first word no longer allocates memory on each letter ([record](docs/sdlc/changes/2026-12-07-s-capitalize-no-alloc.md)).
- A letter typed after a Backspace inside a word no longer allocates memory ([record](docs/sdlc/changes/2026-12-07-s-backspace-keeps-buffer.md)).
- With "Escape gives back the typed keys" off, Escape with Cmd, Option or Control held, under Secure Input or in English mode now cancels a pending sentence capital, as it does with the switch on ([record](docs/sdlc/changes/2026-12-07-m-escape-switch-in-engine.md)).

## 0.4.2 — 2026-12-06

### Changed

- A new install switches the language with a tap of Control+Shift, as in Unikey, instead of Option+Z; an existing install keeps its shortcut ([record](docs/sdlc/changes/2026-12-06-s-control-shift-default.md)).
- Escape learns a word only when you roll the same word back a second time, so an Escape that closes Spotlight or a dialog no longer teaches it; Settings → Learned Words → "Escape gives back the typed keys" turns Escape's roll-back off ([record](docs/sdlc/changes/2026-12-06-m-escape-learns-twice.md)).

## 0.4.1 — 2026-12-06

### Fixed

- Vietnamese in Spotlight: a changed word now reaches Spotlight instead of the app behind it, without a stray letter from Spotlight's suggestion ([record](docs/sdlc/changes/2026-12-06-s-spotlight-key-focus.md)).

## 0.4.0 — 2026-12-06

### Added

- While a Chinese, Japanese or Korean input method is active, keys pass through to it and the menu names it ([record](docs/sdlc/changes/2026-12-06-m-cjk-pass-through.md)).
- Settings → General → Backup saves every setting, your abbreviations, learned words and remembered apps to one file, and restores them on this Mac or another ([record](docs/sdlc/changes/2026-12-06-m-settings-backup.md)).
- Settings → About → Check for updates daily (off by default) checks once a day, and the menu offers a newer version; constitution § III amended to allow it ([record](docs/sdlc/changes/2026-12-06-m-daily-update-check.md)).

### Changed

- With the default settings the engine allocates nothing on a letter key, and a key costs about 60 ns instead of about 100 on an M4 ([record](docs/sdlc/changes/2026-12-06-m-faster-engine-2.md)).
- The project moved to the bigin-guild organization: the source is at github.com/bigin-guild/rustkey, and Homebrew installs with `brew install --cask bigin-guild/tap/rustkey`. Check for Updates asks the new repository. Old github.com/bigin-io links redirect.

### Fixed

- An abbreviation expansion pasted with a line break is refused with "An expansion is one line, with no line breaks." instead of the length rule ([record](docs/sdlc/changes/2026-12-06-s-abbreviation-line-break.md)).
- When abbreviations.tsv can't be read and a change then can't be saved, Settings says both, not only "not saved" ([record](docs/sdlc/changes/2026-12-06-s-abbreviation-save-unreadable.md)).
- Settings → Learned Words refuses a word typed with Vietnamese marks (`rồi`), which could never match the keys, and says to type the keys ([record](docs/sdlc/changes/2026-12-06-s-learned-word-marks.md)).

## 0.3.0 — 2026-12-06

### Added

- Rustkey opens at login once it runs from Applications; Settings → General → Open at login turns that off (#11).
- Typing follows the keyboard layout: AZERTY, QWERTZ, Dvorak and Colemak type Vietnamese by the letters on their keys (#13).
- Settings → About opens the license and the open-source notices, which now ship inside the app (#14).
- Settings → General lists the apps with a remembered language, to change or forget them (#18).
- VNI input: digits after the letters add the marks (`a1` → á, `d9` → đ); choose it in Settings → Typing (#19).
- The menu, Settings and alerts are in Vietnamese on a Mac set to Vietnamese ([record](docs/sdlc/changes/2026-12-05-m-vietnamese-ui.md)).
- Your own abbreviations: Settings → Typing → Abbreviations edits the list, which starts as the built-ins, and imports or exports it as TSV ([record](docs/sdlc/changes/2026-12-05-m-user-abbreviations.md)).
- Settings → Shortcuts → Change… sets your own language switch: a chord such as Control+Shift+Z, or a tap of modifiers alone such as Control+Shift ([record](docs/sdlc/changes/2026-12-05-m-custom-shortcut.md)).
- Settings → Typing → Capitalize sentences puts a capital letter after `.`, `!` or `?` and a space, or after Return; off by default ([record](docs/sdlc/changes/2026-12-05-m-sentence-capitals.md)).
- Settings → General → Interface language shows Rustkey in Tiếng Việt or English whatever the Mac's language ([record](docs/sdlc/changes/2026-12-05-m-interface-language.md)).
- The menu bar shows the RK mark beside an `EN` or `VI` badge that takes the menu bar's colour ([record](docs/sdlc/changes/2026-12-05-s-menu-badges.md)).
- An English word whose Vietnamese form is no real syllable comes back as typed: `more` stays `more`, not `mỏe` ([record](docs/sdlc/changes/2026-12-06-m-real-syllables.md)).
- Settings → Typing → Quick consonants: `f` → ph, `j` → gi, `w` → qu to start a word, `g` → ng, `h` → nh, `k` → ch to end one; off by default ([record](docs/sdlc/changes/2026-12-06-m-quick-consonants.md)).
- Settings → Typing → Quick Telex types a doubled consonant as its pair (`cc` → ch, `nn` → ng, `tt` → th); off by default ([record](docs/sdlc/changes/2026-12-06-m-quick-telex.md)).
- Settings → Learned Words → Edit… lists the words Rustkey keeps as typed, to remove one or add your own ([record](docs/sdlc/changes/2026-12-06-m-learned-words-edit.md)).

### Changed

- The engine takes about 100 ns per key, down from about 450 (#31); benchmarks against built-in Telex, EVKey and OpenKey are in `docs/benchmarks.md` (#30).

### Fixed

- A click into another field ends the word being typed, so its letters no longer appear in front of the next field's text ([record](docs/sdlc/changes/2026-12-06-s-click-ends-word.md)).
- Changing a tone and then deleting its vowel no longer leaves a stray key (#9).
- A bug inside the engine passes the key through instead of quitting Rustkey (#10).
- A second copy of Rustkey quits and shows the running copy's Settings (#12).
- The app inside the DMG carries its own notarization ticket, so Gatekeeper can verify it offline (#15).
- The `k0` shortcut, which could never expand, is gone.
- Settings → Typing lays out the Tone choices like the input method's, one row each ([record](docs/sdlc/changes/2026-12-05-s-tone-radio-rows.md)).

## 0.2.0 — 2026-12-04

### Added

- Install with Homebrew: `brew install --cask bigin-io/tap/rustkey` (#5).
- Settings → About checks GitHub for a newer release, only when you click (#6).

## 0.1.0 — 2026-12-04

The first release: Telex input with English auto-restore, learned words, shortcut expansions, per-app modes, the Option+Z and Globe switches, and a menu-bar Settings window.
