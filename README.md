# Rustkey

Vietnamese input for macOS: a pure-Rust Telex and VNI engine and a Swift shell that taps
keys and injects the transformed word, so there is no underlined composition and
no raw keys left behind. Typing works in TextEdit, Chrome, Terminal and other apps.

Website: [rustkey.bigin.vn](https://rustkey.bigin.vn/) · Benchmarks: [docs/benchmarks.md](docs/benchmarks.md)

## Install

With Homebrew, on macOS 13 or newer:

```sh
brew install --cask bigin-guild/tap/rustkey
```

When Settings → General finds a newer version, click "Update Now" (or "Update to
Rustkey <version>" in the menu). Installed from the DMG, Rustkey downloads, checks and
installs it, then reopens; installed with Homebrew, it opens Terminal, which runs
`brew update && brew upgrade --cask rustkey` without asking, reopens Rustkey and closes
the window (it stays open if the window holds other tabs, or if the upgrade fails, with a
line saying Rustkey wasn’t updated under Homebrew's error). The app is notarized; open it once
and grant Accessibility access (below). The first time it runs from `/Applications` (or
`~/Applications`), Rustkey adds itself to System Settings → General → Login
Items so typing is ready after every restart; Settings → General → Open at login
turns that off, and Rustkey never adds itself back. Releases with the DMG are on
[GitHub](https://github.com/bigin-guild/rustkey/releases).

## Uninstall

With Homebrew, `brew uninstall --zap --cask rustkey` quits Rustkey, removes the
app and deletes its data, except the Rustkey input source (below). Without Homebrew, quit Rustkey from its menu, then
delete:

- `/Applications/Rustkey.app`
- `~/Library/Application Support/Rustkey` (learned words and your abbreviations)
- `~/Library/Preferences/dev.rustkey.app.plist` (settings)

Going back to Rustkey 0.4.7 or older leaves the Rustkey input source installed; it
then passes every key through, and the older Rustkey types as it always did.

Either way, delete `~/Library/Input Methods/RustkeyInputMethod.app` (the Rustkey
input source, which Homebrew leaves in place; remove it from System Settings →
Keyboard → Text Input → Edit… first if you added it), and remove Rustkey from
System Settings → Privacy & Security → Accessibility (select it, then −), and from
System Settings → General → Login Items if it is still listed there.

## Build and run

Requires macOS with the Command Line Tools and Rust, with both Mac targets
installed:

```sh
rustup target add aarch64-apple-darwin x86_64-apple-darwin
make app
open Rustkey.app
```

`make app` builds one universal app that runs on Apple Silicon and Intel Macs
with macOS 13 or newer; it stops with the `rustup` command to run if a target is
missing.

macOS asks for Accessibility permission; grant it in System Settings → Privacy &
Security → Accessibility. Until it is granted, Rustkey waits in the menu bar: its
mark shows `!` in place of the language, its menu says what is missing and opens that pane, and typing starts within a second
of the permission being turned on, without a relaunch. Type `vieejt` in TextEdit and it
reads `việt`.

Rustkey signs itself with the first `Developer ID Application` certificate, or failing that the first `Apple Development` certificate, installed on the Mac, so a rebuild keeps the Accessibility permission. It skips revoked certificates and signs by the certificate's SHA-1, so two certificates with the same name don't clash; `RUSTKEY_SIGN_IDENTITY` (a name or a SHA-1) overrides the choice. With no certificate it signs ad-hoc and macOS may ask for the permission again after a rebuild.

macOS can disable the tap under load or on a user-session switch. Rustkey notices within a second, re-enables or rebuilds the tap, and drops the half-typed word. Revoking Accessibility while it runs stops the tap at once instead of leaving the keyboard hanging, and granting it again brings typing back.

## Benchmarks

Rustkey is measured against macOS's built-in Vietnamese Telex, EVKey and OpenKey: memory, CPU and wakeups at idle and while typing, keystroke latency, accuracy, and the engine's time per key next to OpenKey's engine. The results, with the machine they came from and the raw data, are in [`docs/benchmarks.md`](docs/benchmarks.md); the method is in [`bench/README.md`](bench/README.md).

```sh
make bench                      # engine micro-benchmark, no permissions needed
make bench-apps APP=rustkey     # one guided app run (Accessibility, hands off for ~6 min)
make bench-report RESULTS=bench/results/<run>
```

`make bench` fetches OpenKey's engine source (GPL-3.0) at a pinned commit into `build/openkey/` to time it beside Rustkey's; offline, it skips OpenKey and says so. None of this goes into `Rustkey.app`, which still opens no network connection.

## Signing and distribution

Distributing Rustkey outside the App Store needs a paid Apple Developer account, a **Developer ID Application** certificate in the keychain and a notary profile:

```sh
xcrun notarytool store-credentials rustkey-notary --apple-id you@example.com --team-id TEAMID
make dmg
make notarize
```

`make dmg` builds the app, refuses to continue unless it carries a Developer ID signature with the hardened runtime, and writes a signed `Rustkey.dmg`. `make notarize` submits that image, waits for the result and staples the ticket. Set `RUSTKEY_NOTARY_PROFILE` if the profile has another name. The password is never written to the repository or a command line.

`make dmg` and `make notarize` staple only the image. `make release` also notarizes `Rustkey.app` and staples its own ticket before packing it (`./scripts/package.sh --notarize`), so Gatekeeper can verify the app offline once it is dragged out of the image. It does all of this for the version in `macos/Info.plist`. Before building, it stops if any of these hold: the version isn't `<major>.<minor>.<patch>`, the working tree is dirty, the commit isn't pushed, `gh` isn't logged in, or the version's release or tag already exists. It then publishes the GitHub Release `v<version>` with the DMG and writes the Homebrew cask to `build/rustkey.rb`, which goes to the `bigin-guild/homebrew-tap` repository (`knowledge/runbooks/release.md`).

## Menu bar and Settings

Rustkey shows its RK mark beside a badge for the frontmost app's language,
`EN` or `VI`. It takes the menu bar's colour. While Rustkey can't type (the
Accessibility permission is missing, or another app holds Secure Input), the
badge shows `!` instead, whichever language is on and even with the badge turned off.
Terminals, IDEs and Adobe apps start in English; choosing a language in the
menu remembers it for that app, and the switch shortcut or a tap of the Globe
(fn) key toggles the current app. The shortcut is a tap of Control+Shift on a
new install and Option+Z on an install that ran an earlier version, unless you
choose another. A Globe chord (fn+arrows, fn+F-keys, fn+click) or a hold longer
than half a second never toggles. The menu also switches the input method
(Telex or VNI, the current one checked, as in Settings → Typing), holds Settings
and Quit, and shows a lock with a hint while Secure Input is on, naming the app
that holds it (or, when the login window keeps it after an unlock, saying to lock
and unlock the Mac), and the
input method's name with a hint while a Chinese, Japanese or Korean one is active. Opening Rustkey
again while it runs shows its Settings. A second copy (say a build beside the
installed app) quits at once, and the copy already running shows its Settings,
so only one copy ever reads the keyboard.

Settings has five tabs and opens on Typing. Typing holds the default language (for apps without
a remembered mode), the remembered apps (Edit… lists each app with a language
chosen for it, where you can switch it between VI and EN or forget it, so it
goes back to its default), the input method (Telex or VNI, Quick Telex and Quick consonants, with short examples under each toggle and full rules on hover) and the tone style (Old `hòa` / New
`hoà`); Shortcuts holds which keys switch the language (a shortcut you choose, on a new
install a Control+Shift tap at first, and Globe, both on by default) and whether Escape gives back the typed keys (on by default); Text holds the abbreviations, the learned words (Edit… shows each word, lets you remove one, add one by its keys, type the keys and press Keep as to keep the word they show, such as `ể` for `eer`, or Clear All… with confirmation); General holds whether Rustkey opens at login, whether the menu bar shows the language badge (on by
default; off leaves `VI` / `EN`), the interface language, a backup of all settings, the update check and "Check for
updates daily" (off by default; a newer version then shows as "Download Rustkey
<version>" in the menu, until a check finds nothing newer or you update, or until the next launch after
a check you start fails; "a
day" is 24 hours by the Mac's clock); About holds the version, the license,
the open-source notices and a link to the source code. The
license and the notices open in TextEdit (or your default text app). All settings are remembered across launches.
macOS gives the Globe key its own action too, so set System Settings → Keyboard
→ "Press 🌐 key to" → Do Nothing to have Globe only switch Rustkey.

Shortcuts → Change… records your own switch: press a chord such as
Control+Shift+Z, or tap two or more modifiers alone, such as Control+Shift (the
Unikey habit): press them together and let go within half a second with nothing
else in between. A chord needs Control or Option, or Command with another
modifier, since Shift+letter is typing and Command+letter is an app's menu
command; a single modifier can't be a tap, and Control+Option alone is
VoiceOver's key, so it's refused too. Escape cancels, and nothing switches
the language while recording. A chord is taken from the app like Option+Z; a
modifier tap still reaches the app, as Globe does.

The menu, Settings and alerts are in Vietnamese when Vietnamese comes first in
System Settings → General → Language & Region, and in English otherwise. To
change Rustkey's language alone, choose Tiếng Việt or English in Settings →
General → Interface language (Follow macOS goes back to the Mac's language), then
Restart Now. It is the same setting as Rustkey's entry under Applications in that
pane, so either place shows the other's choice.

Settings → General → Backup → "Back Up…" saves every setting, your
abbreviations, learned words and remembered apps to one JSON file
(`Rustkey Settings.json`, readable by you only), and "Restore…" puts them all
back on this Mac or another after asking first. Open at login and "Check for
updates daily" aren't included.
The backup holds your learned words, so a copy saved in a synced folder (iCloud
Drive, Dropbox) syncs with it.
A file that isn't a Rustkey backup, or has a value Rustkey would refuse, is
refused whole and nothing changes. A key missing from the file leaves that
setting as it is.

## Privacy

Rustkey never logs typed characters, never uses the clipboard and opens no
network connection on its own. The one exception is the update check: when you
click Settings → General → "Check for Updates…", or at most once a day if you turn
on "Check for updates daily" there (it is off unless you do), Rustkey sends one HTTPS `GET` to
`api.github.com` for the latest release's version, and compares the answer with
the installed version on the Mac. The request's headers are fixed:
`User-Agent: Rustkey`, `Accept: application/vnd.github+json` and
`Accept-Language: en`, plus what the system's HTTP stack adds to every
request (the host and path, `Accept-Encoding`, and connection details that
differ between HTTP/1.1 and HTTP/2). There are no cookies and nothing about
you, your Mac or its settings, though GitHub, like any server, sees the IP
address the request comes from. If the Mac uses a proxy, the proxy sees the
connection to `api.github.com` too. Clicking "Update Now" (or its menu item) sends one more
HTTPS `GET`, for that release's `Rustkey.dmg` on `github.com` (which redirects to GitHub's
release-asset host), with the same kind of fixed headers (`User-Agent: Rustkey`,
`Accept: application/octet-stream`, `Accept-Language: en`) and no cookies. Rustkey installs
it only if macOS confirms the disk image and the app in it are notarized and signed by the
same developer as the running copy; otherwise nothing changes and it offers the download
link. Only the word currently being typed, the words you
have learned and the last 100 words you rolled back once with Escape are held in
memory. It stores the words you roll back twice with Escape, one
per line, in `~/Library/Application Support/Rustkey/learned_words.txt`; nothing
is sent anywhere, and Settings lists the words, removes one, adds one (by its keys, or as the word with marks it shows) or clears the list. Everything else
it keeps is in its preferences (`~/Library/Preferences/dev.rustkey.app.plist`): the
language per app (by bundle ID) and the one in use, every setting in Settings (the default
language, the input method, the Quick options, the tone style, the switch shortcut and Globe,
Escape, the badge, the interface language, the daily update check), when the update check
last ran and the newest version it found, and whether Rustkey has already offered to open at
login and to add its input source. Your abbreviations are in
`~/Library/Application Support/Rustkey/abbreviations.tsv`. A backup goes only to the file
you choose in Settings → General → Backup. When Secure Input is enabled, every key passes through
untouched, the word buffer is dropped and nothing is learned. The Rustkey input source reads
the same settings and asks the browser only for the caret's position, never the text of the field.

## Layout

- `rust/engine` — the pure engine: Telex and VNI transforms, tone placement, word buffer.
  No OS code, no dependencies beyond `std`.
- `rust/ffi` — the C ABI bridge; all key mapping and pass/replace decisions.
- `macos` — the Swift shell: event tap and text injection.

## English words

An English word is restored to the keys you typed when the word ends: at Space,
Enter, a punctuation mark or, in Telex, a digit (`cert,` and `text.` come out as typed).
Arrows and other keys that move the caret, and a click, end the word without changing it. The engine
checks the built-in list (`text`, `expect`, `window`) first, then whether the
rendering is a valid Vietnamese syllable: `build` and `script` render strings no
Vietnamese syllable allows, so they come back as typed. So does a syllable ending
in `c`, `ch`, `p` or `t` with a huyền, hỏi or ngã tone, which Vietnamese never
writes: `cert` shows `cẻt` while you type it and becomes `cert` at Space. An
English word whose rendering follows the rules but is no syllable Vietnamese
uses comes back too: `more` shows `mỏe` and becomes `more`. The syllables
Vietnamese uses are listed in `rust/engine/data/vietnamese_syllables.txt`, drawn
from Hồ Ngọc Đức's Viet74K word list plus a few it lacks and the other i/y
spelling (kĩ, kỹ); keys that are no English word keep their rendering, so
`uwmf` still gives `ừm`. A few chat short forms keep what you typed in Telex and VNI alike:
`đc`, `đk`, `đt`, `đh`, `đg` and `ể` (`ddc`, `d9c`, `eer`), listed in
`rust/engine/data/chat_words.txt`. An abbreviation in capitals keeps its marks too, with no vowel and a `Đ`, or with one marked vowel
among consonants when the keys are no English word (`UWCLN` → `ƯCLN`, `BCHTUW` → `BCHTƯ`):
`DDL` (VNI `D9L`) gives `ĐL`, `HDDND` gives `HĐND`; so do English ones spelt that way (`HDD` → `HĐ`),
where Escape gives the keys back. In Telex, pressing a doubled `a`, `e`, `o` or `d` a third time
always gives the two plain letters, in any word (`DDDL` → `DDL`, `aaa` → `aa`, `addd` → `add`),
and a second `w` that takes a horn or breve off ends as shown unless the keys are an English word (`tuww` → `tuw`). Doubled
letters come back as typed (`different`, `address`, `mass`). A tone key pressed
twice to undo it is dropped when only the word without it is one of the 10,000
most common English words (`worrk` → `work`, `carr` → `car`, `ass` → `as`, `off` → `of`, while `error` and
`passport` stay; the lists leave out `ass` and `off`, typed `asss` and `offf`); three in a row end as two (`passs` → `pass`). Otherwise the
typed keys stay when they are one of 97,592 English words (`berry`, `gossip`),
the word without the undo keys when it is (`toolbarr` → `toolbar`), and what
the screen shows when neither is (`befforr` → `befor`). A rare word outside that
list with a real double `s`, `f`, `r`, `x` or `j` loses a letter; Escape
restores it. A Vietnamese word keeps
its rendering, and your own Space or Enter still reaches the app. The built-in
English list is `rust/engine/data/english_words.txt`, compiled into the engine.

An English word whose rendering is a real Vietnamese syllable (`row` → `rơ`)
and that is not on the built-in list still needs Escape, which gives back the keys
you typed. A vowel that reached back for a circumflex is taken off by typing it
once more, as an adjacent `eee` is: `theme` is the free-order spelling of `thêm`,
so type `theeme` (or `themee`) for `theme`, and `hoomo` for `homo`; the keys
after it are plain letters (`theemes` → `themes`). Roll the same word back a second time and it is remembered and stays
English from then on; one Escape alone, such as the one that closes Spotlight or a
dialog, learns nothing, and a word rolled back once is forgotten when Rustkey quits.
Settings → Shortcuts → "Escape gives back the typed keys" (on by default) turns
this off: Escape then ends the word and reaches the app, and nothing is rolled back or learned.

A word Rustkey gives back as keys that you want as Vietnamese, such as `ể`
(typed `eer`, which is an English word), goes in the same list with its marks:
in Settings → Text → Learned words → Edit…, type its keys (or paste the word) and
press "Keep as ể". The latest choice wins: keeping `ể` replaces the keys `eer`
if they were learned before, and learning `eer` again replaces `ể`. A kept
word still matches after you switch the tone style, and a shortcut on the same
keys still expands. A learned word with marks stays as shown when
it ends; one without marks stays as the keys typed. Matching is exact: `Ể`
typed with Shift is another word.

## Abbreviations

A shortcut expands when the word ends: `vn` becomes `Việt Nam`, `ny` becomes
`người yêu`, `mn` becomes `mọi người`. Words that are not shortcuts are left
alone, an exact shortcut wins over auto-restore, and matching is by the exact
keys typed (`VN` is not `vn`). A word typed straight after `.`, `@`, `/`, `\`,
`:`, `-`, `_`, `=`, `&`, `?` or `#` is part of a domain, path or email address and never expands:
`google.vn` stays `google.vn`. A shortcut followed by one of them waits for the
next key: Space or Return expands it (`vn.` then Space gives `Việt Nam.`), any
other key leaves it (`vn.com` stays `vn.com`).

Settings → Text → Abbreviations → Edit… changes the list. It starts as the
built-in shortcuts (`rust/engine/data/abbreviations.tsv`). Add a shortcut (1–32
letters or digits) and what it becomes (up to 500 characters on one line, no tabs or
control characters; Settings says so when a pasted one has a line break). Adding one that exists changes it, selecting a row fills the
fields, and Return adds what the fields hold. Remove takes one out.
The ⋯ menu imports a file (its shortcuts replace the same ones, the rest are
added), exports the list, or restores the defaults. Files are UTF-8
(a byte-order mark and Windows line endings are fine), `shortcut<TAB>expansion`
per line, with `#` comments. A shortcut can't start with `#`. Your list is kept in
`~/Library/Application Support/Rustkey/abbreviations.tsv`, written only once
you change something. If that file can't be read, Rustkey uses the built-in
list, leaves the file as it is, and Settings names the bad line, even when a
change then can't be saved; your next change
first keeps that file as `abbreviations.tsv.bak` (`.bak-2` and so on when an older
backup is there).

## The Rustkey input source (Chrome, Cốc Cốc, Edge, WebKit apps)

Chrome, Cốc Cốc and Edge draw the page between the two steps of a replacement,
so the selection Rustkey makes flashes for a moment as you type. The optional
**Rustkey** input source avoids that: while it is the selected input source,
Rustkey types in those three browsers through macOS's input-method interface,
which replaces the letters in one step, with no selection and no underline.
It types the same way in apps built on the system WebKit, such as Tauri apps:
Rustkey reads which apps load WebKit from their executable, once per app.
Apple's own apps, Safari included, stay on the tap. WebKit handles a typed
letter before the Backspace sent just ahead of it, so on the tap Rustkey waits
15 ms after the backspaces there to keep the mark; the word still flickers.
An app run without a bundle, such as a Tauri dev build started from
`target/debug`, has no bundle ID for the input source to know it by: it stays on
the tap, with the same wait.

Rustkey installs it the first time it runs. Until you add it, Settings → General
shows "Open Keyboard Settings…" with these steps. To use it, open System Settings →
Keyboard → Text Input → Edit…, click + at the bottom left, choose Vietnamese, then
Rustkey, click Add, and select Rustkey in the input menu. If Rustkey is not in the
list, log out and in again. If it is still missing, look in `~/Library/Input
Methods`: if `RustkeyInputMethod.app` is not there, quit and reopen Rustkey; if
another app has that name, Rustkey won't replace it, so move it away and reopen
Rustkey. Keep Rustkey selected: there is no need to switch back to ABC, since
Rustkey's VI/EN switch and shortcut type English as before, and every app
outside the browsers and WebKit apps types the same under any input source. The
menu bar item and the per-app languages work as before. English, a Secure Input
field, or another selected input source sends the browsers and WebKit apps back
to the tap (see Injection strategies), where a flash, when Chrome shows one,
covers only the letters that change.
The input menu shows the source with an RK icon, whichever language Rustkey is in;
macOS updates that icon only after you log out.

Google Docs reports only the last letter it has, so a change to more than one
letter there passes the key through unchanged and ends the word; Docs did not
type reliably with Rustkey before either.

## Injection strategies

Without the Rustkey input source selected, the app that has the keyboard decides how the replacement is injected (by its bundle ID, or for WebKit apps by what its executable loads):

| App | Strategy |
|---|---|
| Chrome, Cốc Cốc, Edge | select the letters that change (Shift+Left each), then type them |
| Spotlight | select the current word, then retype it |
| Terminal, Cursor | keys 5 ms apart (backspaces and characters) |
| apps built on the system WebKit (Tauri), not Apple's | backspaces, a 15 ms wait, then the text |
| Adobe apps | keys 20 ms apart |
| everything else (TextEdit, Word, …) | fast |

Outside Spotlight, a replacement deletes (or selects) and retypes only the letters after
the ones it leaves unchanged (`vie` + `e` sends one backspace and `ê`), so the caret
never jumps back to the start of the word.

A replacement that would pace past 100 ms falls back to the fast path, so one key
cannot freeze the tap. Every event is posted to the app that has the keyboard when
the key arrives, and marked so the tap never reprocesses it. That is usually the
frontmost app; Spotlight's panel takes the keyboard without becoming frontmost, so
Rustkey asks Accessibility which app has it. Spotlight types in the language of the
app behind it. `make test-shell` checks
the bundle-ID mapping and the decision-path budget.

## Editing

`w` marks the word's vowel group wherever you type it: `oiw` gives `ơi`,
`nguoiwf` gives `người` and `truongw` gives `trương`. `uo` becomes `ươ` once a
letter follows it (`dduowcj` → `được`), while `huow` and `thuowr` keep `huơ`
and `thuở`.

A repeated `a`, `e` or `o` reaches back the same way, over a final consonant or
a glide: `tienges` gives `tiếng`, `vietej` gives `việt`, `homo` gives `hôm` and
`toio` gives `tôi`. English words whose rendering is not Vietnamese (`photo`,
`data`, `piece`) come back as typed; a few that render a real word (`theme` →
`thêm`) stay Vietnamese, and Escape restores them.

A later mark replaces the other one on the same vowel, as in VNI: `a` turns `ă`
into `â` and `w` turns it back (`tawsta` and `taastw` give `tất` and `tắt`), and
`o` and `w` do the same for `ô` and `ơ` (`towo` gives `tô`, `coow` gives `cơ`).
A few rare English words now render a word this way (`caraway` → `cẩy`,
`macaws` → `mắc`); Escape restores them.

A `d` typed later in the word strokes a leading `d`: `dadjm` gives `đạm`,
`doand` gives `đoan` and `duongdfw` gives `đường`. It reaches back only over
vowels and a final consonant, so `demand` and `dated` keep their letters, and
the common English words `did`, `dad`, `deed(s)` and `defend` end as typed.

Backspace removes one visible letter at a time. A composed letter (`â`, `ơ`, `đ`)
and the tone that belongs to it go together; Escape restores the raw keys still
typed.

## Simple Telex

Rustkey's Telex is the "Simple Telex" some input methods offer as an option: `w`
on its own stays `w`, and only after a vowel does it add the horn or breve
(`uw` → ư, `aw` → ă, `tuwf` → từ). Typing ư at the start of a word takes `uw`.

## Quick Telex

Settings → Typing → Quick Telex (off by default) types a doubled consonant as its
pair: `cc` → ch, `gg` → gi, `kk` → kh, `nn` → ng, `pp` → ph, `qq` → qu, `tt` → th,
anywhere in the word (`ccos` → chó, `lannf` → làng, `saccj` → sạch). The same key
a third time undoes the pair (`ccc` → cc), and the word ends that way unless the keys are a
common English word. An English word the pair turns into a
non-word comes back as typed when it ends (`apple`, `letter`); one that ends in
`nn` and makes a real syllable stays Vietnamese (`mann` → mang), so press Escape
for it. VNI is unchanged.

Settings → Typing → Quick consonants (off by default) gives one key for a
two-letter consonant: `f` → ph, `j` → gi, `w` → qu to start a word (`fas` → phá,
`jaf` → già, `wys` → quý), and `g` → ng, `h` → nh, `k` → ch after a vowel (`ag`
→ ang, `sakj` → sạch). The same key again undoes it (`ff` → f, `agg` → ag), and
Backspace removes the pair at once. English words come back as typed when they
end (`big`, `with`, `fine`), and so does a common English word of three letters
or more even when it makes a Vietnamese syllable (`dog`, `ask`, `was`); type the
consonant in full for the Vietnamese word (`bang`, `quas` → quá). Two keys stay
Vietnamese (`ah` → anh, `fa` → pha, `we` → que). A rarer English word that makes a
syllable stays (`jam` → giam), so press Escape after it twice and Rustkey learns it. Both work with Telex only.
`rustkey type --quick "ccos lannf fas sakj"` tries them from the command line.

## VNI

Settings → Typing → Input method switches to VNI, where digits after the letters
add the marks: 1 sắc, 2 huyền, 3 hỏi, 4 ngã, 5 nặng, 6 the circumflex (â ê ô),
7 the horn (ơ ư), 8 the breve (ă), 9 đ, and 0 takes the tone off. A mark may come
anywhere after its vowel (`vie65t` and `viet65` both give `việt`), the same digit
twice undoes the mark and types the digit (`a11` → `a1`), and a digit with
nothing to mark stays a digit (`h2o`, `2024`). In VNI the letters s, f, r, x, j
and w are plain letters. When a word ends and isn't Vietnamese, it goes back to
the keys you typed (`abc1`). The top-row digits are VNI keys (on AZERTY, the
digit the key types with Shift); Shift+digit symbols and the keypad end the word
as in Telex. `rustkey type --vni "vie65t"` tries it from the command line.

## Keyboard layouts

Rustkey reads the letter your keyboard layout prints on each key, so AZERTY,
QWERTZ, Dvorak and Colemak type Vietnamese by the letters on their keys: on
AZERTY, the key labelled `a` pressed twice gives `â`. A letter outside A–Z (`é`,
`ç`, Cyrillic) passes through untouched and ends the word. A punctuation mark
ends it the way Space does, and so does a digit in Telex; in VNI a digit is a
mark key. Rustkey judges a key by what it types with the Shift you hold
(AZERTY's Shift+`é` is `2`). Keypad keys behave as they always
have. Switching layouts takes effect on the next key and drops the word being
typed. On a layout without Latin letters (Russian, Greek) every key passes
through, so nothing changes while the menu still shows `VI`. Dead keys (AZERTY's
`^`, QWERTZ's `´`) end the word: type a composed letter such as `ê` with the
input method instead (Telex `ee`, VNI `e6`). A chord shortcut stays on its key's position, and Settings and the
menu name it by the current layout: Option+Z shows as Option+W on AZERTY.

## Chinese, Japanese and Korean input methods

While a Chinese, Japanese or Korean input method is the current input source
(Pinyin, Zhuyin, Kana, Romaji, 2-Set Korean and the like), every key passes
through to it and the word being typed is dropped. The menu says which input
method is active, with a hint to switch to a layout such as ABC. Switching back
types Vietnamese again on the next key. Japanese's alphanumeric mode is not
paused. Other input methods are not paused either: choose a keyboard layout to
type with Rustkey.

## Capitals

Shift and Caps Lock type Vietnamese capitals: `VIEETJ` gives `VIỆT`, and
`Ddaf` gives `Đà`. Each letter keeps the case you typed it in, and a mark key
takes the case of the letter it marks. English words come back with their
capitals (`Text`, `BUILD`). Shortcuts with Control, Option or Command still
pass through untouched.

## License

Rustkey is licensed under the GNU General Public License v3.0; see `LICENSE`.
Bundled word lists from GõViệt (MIT) and Gõ Nhanh (BSD 3-Clause) keep their own
licenses, listed in `ATTRIBUTION.md`.
