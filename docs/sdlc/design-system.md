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
  Settings tabs `gearshape` (General), `keyboard` (Typing), `command`
  (Shortcuts), `book` (Learned Words) and `info.circle` (About).
- Three exceptions: the status item's language badges (`StatusBadge-*.svg`), the app's
  own icon (`NSApp.applicationIconImage`, 64 pt) at the top of Settings' About
  tab, and the Rustkey input source's icon in the input menu
  (`macos/Assets/rustkey-input-source.svg`: the letters RK cut out of a square with
  14 % rounded corners, built at 16 and 32 px into a template `icon.tiff`, the same in
  either language; macOS refreshes it only after logout). No emoji as icons and no
  other custom image assets in the UI.

## Layout

- The Settings window is toolbar tabs: an `NSTabViewController` with the
  toolbar tab style in a window with the preference toolbar style, five tabs in
  the order General, Typing, Shortcuts, Learned Words, About, and the selected tab's
  name as the window title. Each tab is a SwiftUI `Form` with the grouped style
  and its own margins (no extra padding), 380 pt wide
  (`SettingsLayout.windowWidth`), never scrolling: the window takes the selected
  pane's fitting height and keeps its top edge in place.
- Spacing follows the Form's standard row spacing; no custom spacing tokens
  beyond that value.
- General's sections, in order: Default language (the segmented picker, then a
  `LabeledContent` row "Remembered apps" whose value is the count, "None",
  "1 app" or "N apps", in `.secondary`, beside a system `Button` "Edit…",
  disabled at none, accessibility label "Edit remembered apps"), Startup, Menu
  bar, Backup (below), Language: the menu-style picker "Interface language" (Follow macOS, Tiếng
  Việt, English; the language names through `Text(verbatim:)`), which, while the
  choice differs from the language running now, adds a `Button` "Restart Now"
  and the footer "Restart Rustkey to change its language." Edit… opens an AppKit sheet on the Settings window, 380 × 320 pt: the
  title "Remembered apps" (`.headline`), a `List` with one row per app (its
  name, or its bundle ID when it isn't installed, truncated in the middle; a
  segmented `VI` / `EN` picker, accessibility label "Language for <app>"; a
  `Button` "Forget", accessibility label "Forget <app>"), sorted by name, or
  "No app has a remembered language." in `.secondary` when empty; then a
  divider and "Forget All" (disabled when empty) and "Done" (the default
  button, Return). Escape closes the sheet too; a change in it applies at once.
  The row's tooltip is the app's bundle ID. Startup is
  one `Toggle` ("Open at login"), on only while macOS reports the login item
  enabled; a plain `Button` ("Open Login Items Settings…") only while macOS
  reports it switched off or awaiting approval; and a footer for the state
  (ready, awaiting approval, refused to add or remove, or a copy outside
  Applications, where the toggle is disabled). A change to these rows refits
  the window, as About's update result does.
- The menu bar item is one template image, 12 pt high (about 37 pt wide): the
  RK mark beside a rounded box with the frontmost app's language, `EN` or `VI`
  (`macos/Assets/rustkey-badge-en.svg` and `-vi.svg`, bundled as
  `StatusBadge-en.svg` and `StatusBadge-vi.svg`). The letters are holes in the
  box, so the menu bar tints it for light, dark and the highlighted item.
  Without the badge (Settings' "Show the language badge" off, or the file
  missing) the title is the text `VI` / `EN`.

## Components and states

- The optional "Rustkey" input source, listed under Vietnamese in System Settings
  and the input menu: installed on launch, never selected for the user, no input
  modes. Its icon sits beside the status item's badge in the menu bar; it shows
  no language and changes nothing in Rustkey's own menu.

- `NSStatusItem` with the badge (the text `VI` / `EN` when the badge is off or
  missing), and an accessibility label naming the
  language ("Rustkey: Vietnamese" / "Rustkey: English").
- `NSMenu` items: a check mark on the active language, the shortcut hint, then a separator and
  "Telex" and "VNI" (the names in every language, a check mark on the current
  method; choosing one is Settings' input method choice), a disabled Secure Input
  lock item plus its hint, "Download Rustkey <version>" ("Tải về Rustkey <version>"; only while a check
  has found a newer version, across relaunches and failed automatic checks; a failed
  click on "Check for Updates…" hides it until the next launch; it opens the release page), Settings, Quit. The Secure Input item is present only
  while `IsSecureEventInputEnabled()` is true. While a Chinese, Japanese or
  Korean input method is active, a disabled `keyboard` item names it ("Pinyin –
  Simplified is active") with a hint line, after the Secure Input item.
- While Accessibility is not allowed, the menu opens with a disabled title
  ("Rustkey needs Accessibility access") and two short hint lines
  (`PermissionNotice.menuHints`; a menu item never wraps), then
  "Open Accessibility Settings…" (opens the Accessibility pane) and a separator.
  No icon. The items go away once the permission is on.
- SwiftUI `Picker` with the segmented style for the default language, and the
  radio-group style for the input method and the tone style. Settings' Typing
  tab: an "Input method" section first (Telex "Telex (aa → â, s → á)", VNI
  "VNI (a6 → â, a1 → á)", Telex by default, then the `Toggle`s "Quick Telex"
  ("Telex nhanh") and "Quick consonants" ("Phụ âm nhanh"), both off by default
  and disabled while VNI is chosen, and the footer "Quick Telex: cc → ch, gg →
  gi, kk → kh, nn → ng, pp → ph, qq → qu, tt → th. Quick consonants: at the
  start of a word f → ph, j → gi, w → qu; at the end g → ng, h → nh, k → ch.
  Telex only."), then "Tone". Both radio pickers hide
  their label (the section header names them), so each choice is its own row
  with the radio on the right. Next, "Capitals" ("Chữ hoa"), with the `Toggle`
  "Capitalize sentences" (off by default) and the footer "Capitalizes the first
  letter after . ! or ? and a space, or after Return. Not at the start of a
  field." Last comes a section with the `LabeledContent` row
  "Abbreviations": the count ("1 shortcut" / "N shortcuts") in `.secondary` beside
  `Button` "Edit…" (accessibility label "Edit abbreviations"). Its footer is the
  hint "A shortcut expands when the word ends: vn → Việt Nam.", or a lasting
  problem with the file (not saved, unreadable, or both); a refused entry or import
  shows in the sheet and goes when it closes. Edit… opens a 380 × 440 pt
  AppKit sheet, built the way Remembered apps is: the title "Abbreviations", a
  `List` of rows (the shortcut, then the expansion in `.secondary` truncated at
  the tail, then `Button` "Remove"; selecting a row fills the fields), the
  `TextField`s "Shortcut" and "Expansion" with `Button` "Add", the shortcut
  column and field sharing one 80 pt width, the problem in `.callout`
  `.secondary`, then a borderless `Menu` (`ellipsis.circle`, accessibility label
  "More": Import…, Export…, Restore Defaults, which asks first in a warning alert
  whose Restore Defaults is the destructive action) and "Done". Return adds while
  both fields hold text, does nothing while only one does, and is Done when both
  are empty. Changing the Shortcut field away from the selected row clears the
  selection. VoiceOver hears each refused Add, Remove, Import or Restore Defaults
  as an announcement of the problem line, every time.
- The status item's badge or title, its accessibility label and the menu check marks
  follow the frontmost app's mode. Terminals, IDEs and Adobe apps start in
  English; a language chosen for an app is remembered and wins until it is
  forgotten in General → Remembered apps.
- Settings' General tab: "Default language" is the fallback for apps without a remembered
  mode; a one-line `Section` footer states that scope. The menu shows a disabled
  hint naming the shortcuts that are on ("Control+Shift or Globe (fn) switches the
  language"), absent when both are off.
- Settings' General tab: the "Menu bar" section holds one system `Toggle`, "Show the language
  badge" ("Hiện biểu tượng ngôn ngữ"), on by default.
- Settings' General tab: the "Backup" ("Sao lưu") section holds a `LabeledContent` row
  "Settings file" ("Tệp cài đặt") with two system `Button`s, "Back Up…" ("Sao lưu…") and
  "Restore…" ("Khôi phục…"), accessibility labels "Back up settings" and "Restore
  settings", and the footer "Holds your settings, abbreviations, learned words and
  remembered apps." Restore asks first in a warning `NSAlert` ("Restore settings from this
  backup?", the Restore button destructive, Escape on Cancel), and a refused file gets a
  warning `NSAlert` with a short title ("This file isn't a Rustkey backup") and a detail
  line that says nothing was changed.
- Settings' Shortcuts tab: the "Switch language with" section holds a system `Toggle` per shortcut,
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
  (the quoted macOS label is the only place the glyph appears).
- Settings' Learned Words tab shows "1 word learned" or "N words learned",
  `Button` "Edit…" (accessibility label "Edit learned words") and a
  system `Button` ("Clear", disabled at zero, accessibility label "Clear learned
  words"). Edit… opens a 380 × 360 pt AppKit sheet built the way Remembered apps
  is: the title "Learned words" (`.headline`), a `List` of the words sorted
  (each with `Button` "Remove", accessibility label "Remove <word>"), or "No
  learned words." in `.secondary` when empty; then `TextField` "Word" with
  `Button` "Add", then `Button` "Keep as <word>" / "Giữ dạng <word>" (the word
  the field shows when it has marks, else the word the typed keys show, from
  the engine; "Keep as shown" / "Giữ dạng hiện ra" when there is none; one
  line, the tail truncated, its full title as help; the field keeps
  `LearnedWordsLayout.fieldMinWidth`, 140 pt),
  and the caption "“Add” keeps the keys you typed, like rows. “Keep as” keeps
  the word with its marks, like ể." in `.callout` `.secondary`; then "Done".
  Return keeps a word with marks (also when Rustkey's own word end turned the
  word the field showed back into its keys), adds other keys, and is Done when
  the field is empty. A refused word
  (a space inside, a letter with a Vietnamese mark for Add, keys that show no
  marks for Keep as) or a change that can't be
  saved beeps and takes the caption's place with its reason ("A learned word is
  one word, with no spaces.", "“Add” takes keys without marks, like rows; use
  “Keep as” to keep a word with its marks.", "These keys show no marks; Add keeps them as typed.", "Rustkey
  couldn't save the learned words. The list is unchanged."), as
  the Abbreviations sheet shows its problem; typing clears it. VoiceOver hears
  each refusal as an announcement of that line, every time.
  Escape closes the sheet. Below the count row, a `Toggle` "Escape gives back the typed keys"
  (on by default). The `Section` footer follows the switch: on, it says that Escape right after
  a word gives back the typed keys and that rolling the same word back twice learns it; off,
  that Escape ends the word and reaches the app. Both say that the words are stored on this
  Mac and never sent, and that Clear removes them.
- Settings' About tab: a first `Section` holds, centred, the app icon (64 pt),
  "Rustkey" (`.headline`), the version ("Version 0.1.0 (1)") and the line
  "Vietnamese Telex and VNI input for macOS" (both `.secondary`). A second `Section`
  holds `LabeledContent` rows: License "GNU GPL v3.0" and Acknowledgments
  "Open-source notices", each a `.link`-style `Button` (hint "Opens in
  TextEdit") that opens the bundled, read-only `LICENSE` or `ATTRIBUTION.md` in
  TextEdit, or the default app without it (plain text when the file is not in
  the bundle), and Source code, a SwiftUI `Link` to the repository that opens
  in the default browser. A third
  `Section` holds the row Updates with a system `Button` "Check for Updates…"
  (disabled while checking), then the result as `.secondary` text ("Checking…",
  "Rustkey 0.1.0 is the latest version.", "Rustkey 0.2.0 is available.",
  "Couldn't check for updates. Try again later."). When a newer version exists,
  a `Link` "Download" opens its release page, and the footer reads "Installed
  with Homebrew?" over the command `brew update && brew upgrade --cask rustkey`
  (monospaced, selectable) and two system buttons: "Copy Command" ("Sao chép
  lệnh"; reads "Copied" once clicked, announced to VoiceOver) and "Update in
  Terminal" ("Cập nhật trong Terminal"), which opens a `.command` script in
  Terminal that runs the command and reopens Rustkey. If Terminal can't open it,
  "Couldn't open Terminal. Copy the command and run it yourself." appears below
  and is announced. Last comes a system `Toggle`
  "Check for updates daily" ("Tự động kiểm tra cập nhật mỗi ngày", off by
  default). VoiceOver announces the result of a click only; a daily check is silent.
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
  accessibility label naming the language.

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
- Vietnamese copy is short and plain and uses macOS's own Vietnamese names for
  its settings: Cài đặt hệ thống, Cài đặt chung, Quyền riêng tư & Bảo mật, Trợ
  năng, Mục đăng nhập, Bàn phím. Accents sit as macOS places them (Xóa, hòa).
- Fixed terms: Kiểu gõ (input method), Dấu thanh (tone), Từ đã học (learned
  words), Gõ tắt (abbreviations), Telex nhanh (Quick Telex, never Gõ tắt), Phụ âm nhanh (quick consonants), Từ tắt (an abbreviation's shortcut), Phím tắt (a keyboard shortcut, never Từ tắt), Phím bổ trợ (a modifier key), Biểu tượng ngôn ngữ (the menu bar's language badge), Ứng dụng đã nhớ (remembered apps), Nhập liệu bảo mật (Secure Input),
  "Nhấn … để chuyển ngôn ngữ" for a shortcut line, Quên (forget), and Chung
  for the General tab (short, so the five toolbar tabs fit at 380 pt).

## Motion and effects

- None beyond the system's menu and window animations. No custom shadows,
  blurs, gradients or glows.

## When something new is needed

A new surface (per-app mode, a personal dictionary, a shortcut editor) extends
this file with its tokens and components before it ships, and reuses the
system controls above. A custom look is a design decision for the owner, not a
default.
