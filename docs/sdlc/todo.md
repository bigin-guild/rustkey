# Todo

## Open

Competitor gap list, user-approved 2026-12-05: every item is built except the address-bar letter drops, which wait on the user.

- [ ] Letters dropped in Spotlight, Safari, Arc and Raycast address bars. Why it waits: the user tests which apps misbehave, since synthetic keys skip the tap (2026-12-05)
- [ ] Abbreviations: when a save fails while abbreviations.tsv is unreadable, show both problems, not only "not saved". Why it waits: review ticket CR3-2, 2026-12-05-m-user-abbreviations (2026-12-05)
- [ ] Abbreviations: say "no line breaks" when an expansion pasted with one is refused. Why it waits: review ticket CR3-3, 2026-12-05-m-user-abbreviations (2026-12-05)
- [ ] Switch `every_list_entry_is_triaged` (auto_restore.rs) to the real-syllable check and drop `ALLOWED_VALID_SYLLABLES` entries it makes redundant. Why it waits: review ticket L2, 2026-12-06-m-real-syllables (2026-12-06)
- [ ] Engine speed, part two: give `Letter::keys` inline storage and render into a reused buffer in `telex.rs`, the allocations left after 2026-12-06-m-faster-engine (~100 ns per key against OpenKey's ~75). Why it waits: `telex.rs` is mid-change on 2026-12-06-m-quick-telex (2026-12-06)
- [ ] Learned Words sheet: VoiceOver doesn't announce a refused word's reason, only the beep; post an announcement when the line under the field changes. Why it waits: it predates the marks change and covers every refusal (UI review L3, 2026-12-06-s-learned-word-marks) (2026-12-06)

## Done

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
