# Rustkey design system

The app's interface is native macOS: a menu-bar item and a Settings window, plus
a system alert when the keyboard tap is refused. There is no custom visual identity, no custom font, and no
custom color: the system draws the app, and it follows light and dark mode on
its own.

## Platform and type

- AppKit for the menu bar (`NSStatusItem`, `NSMenu`) and SwiftUI for Settings.
- Type: the system font only (SF Pro), through SwiftUI's semantic styles
  (`.body`, `.headline`, `Section` headers). No custom fonts, no point sizes.

## Color

- Semantic colors only: `Color.primary`, `Color.secondary`,
  `NSColor.labelColor`, `NSColor.controlAccentColor`, `NSColor.separatorColor`.
- No raw hex, RGB or opacity for decoration. Light and dark come from the
  system; nothing is styled for one appearance only.

## Icons

- SF Symbols only, sized by the system: `lock.fill` for Secure Input;
  `keyboard` for an active Chinese, Japanese or Korean input method; the
  Settings tabs `keyboard` (Typing), `command`
  (Shortcuts), `book` (Text), `gearshape` (General) and `info.circle` (About).
- Three exceptions: the status item's language and `!` badges (`StatusBadge-*.svg`), the app's
  own icon (`NSApp.applicationIconImage`, 64 pt) at the top of Settings' About
  tab, and the Rustkey input source's icon in the input menu
  (`macos/Assets/rustkey-input-source.svg`: the letters RK cut out of a square with
  14 % rounded corners, built at 16 and 32 px into a template `icon.tiff`, the same in
  either language; macOS refreshes it only after logout). No emoji as icons and no
  other custom image assets in the UI.

## Layout

- The Settings window is toolbar tabs: an `NSTabViewController` with the
  toolbar tab style in a window with the preference toolbar style, five tabs in
  the order Typing, Shortcuts, Text, General, About (a new window opens
  on Typing), and the selected tab's name as the window title. Each tab is a SwiftUI `Form` with the grouped style
  and its own margins (no extra padding), 420 pt wide
  (`SettingsLayout.windowWidth`), never scrolling: the window takes the selected
  pane's fitting height and keeps its top edge in place.
- Spacing follows the Form's standard row spacing; no custom spacing tokens
  beyond that value.
- Typing's first section, "Language" ("Ngôn ngữ"): the segmented picker "Default
  language", then a `LabeledContent` row "Remembered apps" whose value is the count, "None",
  "1 app" or "N apps", in `.secondary`, beside a system `Button` "Edit…",
  disabled at none, accessibility label "Edit remembered apps".
  Remembered apps' Edit… opens an AppKit sheet on the Settings window, 420 × 320 pt:
  the title "Remembered apps" (`.headline`), a `List` with one row per app (its
  name, or its bundle ID when it isn't installed, truncated in the middle; a
  segmented `VI` / `EN` picker, accessibility label "Language for <app>"; a `Button`
  "Forget", accessibility label "Forget <app>"), sorted by name, or "No app has a
  remembered language." in `.secondary` when empty; then a divider and "Forget All"
  (disabled when empty) and "Done" (the default button, Return). Escape closes the
  sheet too; a change in it applies at once. The row's tooltip is the app's bundle
  ID.
- General's sections: "App" ("Ứng dụng"), "Rustkey input source" ("Nguồn đầu
  vào Rustkey", only until the source is added, below), "Backup" ("Sao lưu"), and
  "Updates" ("Cập nhật"). "App" holds the `Toggle` "Open at login" (below), the `Toggle`
  "Show language badge in menu bar" ("Hiện biểu tượng ngôn ngữ trên thanh menu",
  on by default) and the menu-style picker
  "Interface language" (Follow macOS, Tiếng Việt, English; the language names
  through `Text(verbatim:)`), which, while the choice differs from the language
  running now, adds a `Button` "Restart Now". Its footer shows only when the
  user has something to do: the login item's problem (awaiting approval, refused
  to add or remove, a copy outside Applications) and "Restart Rustkey to change
  its language.", joined when both apply. "Open at login" is on only while
  macOS reports the login item enabled, disabled for a copy outside
  Applications; a plain `Button` ("Open Login Items Settings…") follows it only
  while macOS reports it switched off or awaiting approval. A change to these rows refits
  the window, as General's update result and Shortcuts' Escape switch do.
- The menu bar item is one template image, 12 pt high (about 37 pt wide): the
  RK mark beside a rounded box with the frontmost app's language, `EN` or `VI`
  (`macos/Assets/rustkey-badge-en.svg` and `-vi.svg`, bundled as
  `StatusBadge-en.svg` and `StatusBadge-vi.svg`). The letters are holes in the
  box, so the menu bar tints it for light, dark and the highlighted item.
  Without the badge (Settings' "Show language badge in menu bar" off, or the file
  missing) the title is the text `VI` / `EN`.
  While Rustkey can't type (Accessibility missing, or Secure Input on) the box
  shows `!` instead (`macos/Assets/rustkey-badge-blocked.svg`, bundled as
  `StatusBadge-blocked.svg`), even with the language badge off; without that file
  the title is `! VI` / `! EN`. VoiceOver then reads "Rustkey: needs Accessibility
  access" or "Rustkey: Secure Input is on". The Secure Input menu notice names the
  app holding it ("Secure Input is on in <app>"), or, for the login window,
  "Secure Input is stuck on" with "Lock your Mac, then unlock it.".

## Components and states

- The optional "Rustkey" input source, listed under Vietnamese in System Settings
  and the input menu: installed on launch, never selected for the user, no input
  modes. Its icon sits beside the status item's badge in the menu bar; it shows
  no language and changes nothing in Rustkey's own menu.

- `NSStatusItem` with the badge (the text `VI` / `EN` when the badge is off or
  missing), and an accessibility label naming the
  language ("Rustkey: Vietnamese" / "Rustkey: English"), or, while typing is
  blocked, the block ("Rustkey: needs Accessibility access" / "Rustkey: Secure
  Input is on").
- `NSMenu` items: a check mark on the active language, the shortcut hint, then a separator and
  "Telex" and "VNI" (the names in every language, a check mark on the current
  method; choosing one is Settings' input method choice), a disabled Secure Input
  lock item plus its hint (three wordings: "Secure Input is on in <app>" / "Keys pass
  through. Turn it off in <app>, or quit <app>." when the holder is known; "Secure
  Input is stuck on" / "Keys pass through. Lock your Mac, then unlock it." for the
  login window; "Secure Input is on" / "Keys pass through. Turn it off in the app that
  enabled it." when it isn't), "Download Rustkey <version>" ("Tải về Rustkey <version>"; only while a check
  has found a newer version, across relaunches and failed automatic checks; a failed
  click on "Check for Updates…" hides it until the next launch; it opens the release page). A copy that can
  update itself (a Homebrew copy, or one that can replace itself: a writable folder, signed by a team) shows
  "Update to Rustkey <version>" ("Cập nhật lên Rustkey <version>") there instead, which starts the update the
  way "Update Now" does and opens Settings → General; the item is absent while an in-place update runs. Then Settings, Quit. The Secure Input item is present only
  while `IsSecureEventInputEnabled()` is true. While a Chinese, Japanese or
  Korean input method is active, a disabled `keyboard` item names it ("Pinyin –
  Simplified is active") with a hint line, after the Secure Input item.
- While Accessibility is not allowed, the menu opens with a disabled title
  ("Rustkey needs Accessibility access") and two short hint lines
  (`PermissionNotice.menuHints`; a menu item never wraps), then
  "Open Accessibility Settings…" (opens the Accessibility pane) and a separator.
  No icon. The items go away once the permission is on.
- SwiftUI `Picker` with the segmented style for the default language, the
  input method and the tone style, each one row with its label. Settings' Typing
  tab, after "Language": an "Input method" section ("Method": `Telex` | `VNI`,
  the names through `Text(verbatim:)`, Telex by default, with the selected
  method's example as the label's second line, "aa → â, s → á" or "a6 → â,
  a1 → á"; "Tone": "Old (hòa)" |
  "New (hoà)"; then the `Toggle`s "Quick Telex" ("Telex nhanh") and "Quick
  consonants" ("Phụ âm nhanh"), both off by default and disabled while VNI is
  chosen, whose help gives their rules: "cc → ch, gg → gi, kk → kh, nn → ng,
  pp → ph, qq → qu, tt → th. Telex only." and "At the start of a word f → ph,
  j → gi, w → qu; at the end g → ng, h → nh, k → ch. Telex only." Each Quick
  toggle shows a short example subtitle ("cc → ch, gg → gi, …" / "f → ph, j → gi,
  w → qu, …") while Telex is chosen, or "Telex only" ("Chỉ dùng với Telex") while
  VNI is chosen (a disabled toggle may show no tooltip). No section footer. The
  "Method" row reads "Cách gõ" in Vietnamese, apart from the header "Kiểu gõ".
- Settings' Text tab (`book`, "Văn bản") holds one section, "Dictionary"
  ("Từ điển"): the `LabeledContent` row "Abbreviations" ("None" / "1 entry" /
  "N entries" in `.secondary` beside `Button` "Edit…", accessibility label
  "Edit abbreviations") and the `LabeledContent` row "Learned words" ("None" /
  "1 word" / "N words" in `.secondary` beside `Button` "Edit…", accessibility
  label "Edit learned words"). Its footer is "Abbreviations expand when a word
  ends (vn → Việt Nam). Learned words stay on this Mac and are never sent.", or a
  lasting problem with `abbreviations.tsv` (not saved, unreadable, or both); a
  refused entry or import shows in the sheet and goes when it closes.
  Abbreviations' Edit… opens a 420 × 440 pt AppKit sheet, built the way
  Remembered apps is: the title "Abbreviations", a `List` of rows (the shortcut,
  then the expansion in `.secondary` truncated at the tail, then `Button`
  "Remove"; selecting a row fills the fields), the `TextField`s "Shortcut" and
  "Expansion" with `Button` "Add", the shortcut column and field sharing one 80 pt
  width, the problem in `.callout` `.secondary`, then a borderless `Menu`
  (`ellipsis.circle`, accessibility label "More": Import…, Export…, Restore
  Defaults, which asks first in a warning alert whose Restore Defaults is the
  destructive action, Escape on Cancel) and "Done". Return adds while both fields hold text, does
  nothing while only one does, and is Done when both are empty. Changing the
  Shortcut field away from the selected row clears the selection. VoiceOver
  hears each refused Add, Remove, Import or Restore Defaults as an announcement
  of the problem line, every time. A refused Add also beeps, as
  Learned Words' Add and the shortcut recorder do, and so does a Remove,
  Import or Restore Defaults that can't be saved, as in Learned Words; an
  Import refused for its content (a bad line, a missing or non-text file) doesn't.
- The status item's badge or title, its accessibility label and the menu check marks
  follow the frontmost app's mode. Terminals, IDEs and Adobe apps start in
  English; a language chosen for an app is remembered and wins until it is
  forgotten in Typing → Remembered apps.
- Settings' Typing tab: "Default language" is the fallback for apps without a remembered
  mode; a one-line `Section` footer states that scope. The menu shows a disabled
  hint naming the shortcuts that are on ("Control+Shift or Globe (fn) switches the
  language"), absent when both are off.
- Settings' General tab, after App: while the Rustkey input source isn't in the
  input menu (TIS reports it disabled), the section "Rustkey input source"
  ("Nguồn đầu vào Rustkey") with a system `Button` "Open Keyboard Settings…" ("Mở
  cài đặt Bàn phím…", opens System Settings → Keyboard) and the footer "Types in
  Chrome, Cốc Cốc, Edge and Tauri apps in one step, with no flash and no lost
  marks. Under Text Input click
  Edit…, then +, Vietnamese, Rustkey and Add. If Rustkey isn't listed, log out
  and in again." The source is read once when the Settings window is built,
  before its first fit, and whenever the window becomes key; once added, the
  section goes and the window refits. With no Rustkey source listed at all (a
  failed install), there's nothing to add and the section doesn't show.
- Settings' General tab: the "Backup" ("Sao lưu") section holds a `LabeledContent` row
  "Settings file" ("Tệp cài đặt") with two system `Button`s, "Back Up…" ("Sao lưu…") and
  "Restore…" ("Khôi phục…"), accessibility labels "Back up settings" and "Restore
  settings", and the footer "Holds your settings, abbreviations, learned words and
  remembered apps." Restore asks first in a warning `NSAlert` ("Restore settings from this
  backup?", the Restore button destructive, Escape on Cancel), and a refused file gets a
  warning `NSAlert` with a short title ("This file isn't a Rustkey backup") and a detail
  line that says nothing was changed. Below Backup, the "Updates" ("Cập nhật")
  section holds the `Toggle` "Check for updates daily" ("Tự động kiểm tra cập
  nhật mỗi ngày", off by default) and a system `Button` "Check for Updates…"
  (disabled while checking), then the result as `.secondary`
  text ("Checking…", "Rustkey 0.1.0 is the latest version.", "Rustkey 0.2.0 is
  available.", "Couldn't check for updates. Try again later.", "Downloading
  Rustkey 0.2.0…", "Installing Rustkey 0.2.0…", "Couldn't install the update.
  Download it instead.", "Couldn't open Terminal. Run “brew update && brew upgrade
  --cask rustkey” in Terminal yourself.", selectable). When a newer version exists and the copy
  can update itself, a system `Button` "Update Now" ("Cập nhật ngay") is the only
  way offered: a copy that can replace itself installs in place, and it stays,
  disabled, with "Check for Updates…" while that runs, and after a failure only the
  "Download" link remains; the Homebrew copy opens a `.command` script in Terminal
  that runs `brew update && brew upgrade --cask rustkey` without Homebrew's
  confirmation prompt, reopens Rustkey and closes its own Terminal window (a failed
  upgrade leaves the window open on its error, followed by "Rustkey wasn’t updated.
  The error from Homebrew is above.", and a window holding other tabs
  stays open); the
  button is disabled only while Terminal is being asked to open it, the offer line
  stays and nothing is announced once Terminal opens, and if Terminal can't open it
  the failure above shows, is announced, and the button stays enabled to try again. If the install finished but
  Rustkey didn't reopen, the result reads "Rustkey 0.2.0 is installed. Restart
  Rustkey to finish." with the "Restart Now" button, and "Check for Updates…" stays
  disabled until the restart (the running copy would offer the same version again). A `Link` "Download" opens the release page, only for a copy
  that can't update itself (read-only, translocated, unsigned) or after a failed
  install. VoiceOver announces the
  result of a click only; a daily check is silent.
- Settings' Shortcuts tab: the "Switch language" section holds a system `Toggle` per shortcut,
  both on by default: the chosen shortcut, labelled with its name ("Option+Z",
  "Control+Shift": modifiers in the order Control, Option, Shift, Command, then
  the key as the current layout prints it) beside `Button` "Change…"
  (accessibility label "Change the shortcut"), then "Globe (fn) key". Change…
  swaps that row for the prompt "Type a shortcut…" in `.secondary` and `Button`
  "Cancel" (Escape cancels too, and so does leaving the tab or the window); a
  refused shortcut beeps and replaces the prompt with its reason ("Add Control,
  Option or Command", "Add another modifier to Command", "Tap two modifiers,
  like Control+Shift", "Control+Option is VoiceOver's key"). VoiceOver hears the
  prompt and each refusal as announcements. The name, `Button` "Change…" and the
  switch (labelled with the name) are siblings in one row, not a button inside
  the toggle's label. Recording a shortcut turns it on. A long name wraps,
  so the window refits when the shortcut changes and when recording starts or
  ends. A footer tells the user to set "Press 🌐 key to" to Do Nothing
  (the quoted macOS label is the only place the glyph appears). Below that, a
  "Restore keys" ("Khôi phục phím") section holds the `Toggle` "Escape gives back
  the typed keys" (on by default), whose footer explains that Escape after a
  word restores the typed keys and rolling the same word back twice adds it to
  Learned words (or, when off, that Escape ends the word and reaches the app).
- Learned words' Edit… (from Text → Dictionary) opens a 420 × 360 pt AppKit sheet
  built the way Remembered apps is: the title "Learned words" (`.headline`), a
  `List` of the words sorted (each with `Button` "Remove", accessibility label
  "Remove <word>"), or "No learned words." in `.secondary` when empty; then
  `TextField` "Word" with `Button` "Add", then `Button` "Keep as <word>" /
  "Giữ dạng <word>" (the word the field shows when it has marks, else the word
  the typed keys show, from the engine; "Keep as shown" / "Giữ dạng hiện ra"
  when there is none; one line, the tail truncated, its full title as help; the
  field keeps `LearnedWordsLayout.fieldMinWidth`, 140 pt), and the caption
  "“Add” keeps the keys you typed, like rows. “Keep as” keeps the word with its
  marks, like ể." in `.callout` `.secondary`; then "Clear All…" (disabled when
  empty, accessibility label "Clear all learned words"; opens a warning `NSAlert`
  "Clear all learned words?" with destructive "Clear All" and Cancel on Escape)
  and "Done". Return keeps a word with marks (also when Rustkey's own word end
  turned the word the field showed back into its keys), adds other keys, and is
  Done when the field is empty. A refused word (a space inside, a letter with a
  Vietnamese mark for Add, keys that show no marks for Keep as) or a change that
  can't be saved beeps and takes the caption's place with its reason ("A learned
  word is one word, with no spaces.", "“Add” takes keys without marks, like
  rows; use “Keep as” to keep a word with its marks.", "These keys show no marks;
  Add keeps them as typed.", "Rustkey couldn't save the learned words. The list
  is unchanged."), as the Abbreviations sheet shows its problem; typing clears
  it. VoiceOver hears each refusal as an announcement of that line, every time.
  Escape closes the sheet.
- Settings' About tab: a first `Section` holds, centred, the app icon (64 pt),
  "Rustkey" (`.headline`), the version ("Version 0.1.0 (1)") and the line
  "Vietnamese Telex and VNI input for macOS" (both `.secondary`). A second `Section`
  holds `LabeledContent` rows: License "GNU GPL v3.0" and Acknowledgments
  "Open-source notices", each a `.link`-style `Button` (hint "Opens in
  TextEdit") that opens the bundled, read-only `LICENSE` or `ATTRIBUTION.md` in
  TextEdit, or the default app without it (plain text when the file is not in
  the bundle), and Source code, a SwiftUI `Link` to the repository that opens
  in the default browser.
- A launch failure (the keyboard tap refused while Accessibility is allowed) is
  a system `NSAlert`, warning style, with the title and message from
  `PermissionNotice` and two buttons: **Open System Settings** (the default;
  opens the Accessibility pane) and **Quit** (Escape). The app quits after either. It
  is the only surface before the menu-bar item exists. A missing permission is
  not a launch failure: macOS's own prompt asks, and the app waits in the menu bar.
- Settings opens three ways: the menu's Settings item, opening Rustkey again
  while it runs, and launching a second copy, which shows nothing of its own and
  quits while the running copy brings its Settings forward on the last tab used.
- Every interactive control has a visible label; the status item carries an
  accessibility label naming the language, or the block while typing is blocked.

## Language

- Every word the user reads exists in English and Vietnamese. macOS picks the
  language (System Settings → General → Language & Region, for the Mac or for
  Rustkey alone). Settings → General → Interface language writes the same
  per-app setting, so the two always agree; the change shows after a restart.
- English is the key: SwiftUI literals (`Text("…")`, `Toggle("…")`) are looked
  up as they are, and copy built in code goes through `NSLocalizedString`, with
  `%lld` for counts. The Vietnamese is in
  `macos/Resources/vi.lproj/Localizable.strings`.
- Names stay as they are, through `Text(verbatim:)`: Rustkey, Telex, VNI, VI
  and EN, key names (Option+Z, Globe (fn)) and addresses, and the language
  names Tiếng Việt and English, so each reader finds their own.
- The Homebrew update script's Terminal output (the `$ brew …` echo and the
  failure line) stays in English, beside Homebrew's own English output.
- Vietnamese copy is short and plain and uses macOS's own Vietnamese names for
  its settings: Cài đặt hệ thống, Cài đặt chung, Quyền riêng tư & Bảo mật, Trợ
  năng, Mục đăng nhập, Bàn phím. Accents sit as macOS places them (Xóa, hòa).
- Fixed terms: Kiểu gõ (input method), Dấu thanh (tone), Từ đã học (learned
  words), Gõ tắt (abbreviations), Telex nhanh (Quick Telex, never Gõ tắt), Phụ âm nhanh (quick consonants), Từ tắt (an abbreviation's shortcut), Phím tắt (a keyboard shortcut, never Từ tắt), Phím bổ trợ (a modifier key), Biểu tượng ngôn ngữ (the menu bar's language badge), Ứng dụng đã nhớ (remembered apps), Nhập liệu bảo mật (Secure Input), Nguồn đầu vào (an input source, as macOS names it),
  "Nhấn … để chuyển ngôn ngữ" for a shortcut line, Quên (forget), Văn bản (Text),
  and Chung for the General tab (short, so the five toolbar tabs fit at 420 pt).

## Motion and effects

- None beyond the system's menu and window animations. No custom shadows,
  blurs, gradients or glows.

## When something new is needed

A new surface (per-app mode, a personal dictionary, a shortcut editor) extends
this file with its tokens and components before it ships, and reuses the
system controls above. A custom look is a design decision for the owner, not a
default.
