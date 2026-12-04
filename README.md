# Rustkey

Vietnamese input for macOS: a pure-Rust Telex engine and a Swift shell that taps
keys and injects the transformed word, so there is no underlined composition and
no raw keys left behind. Typing works in TextEdit, Chrome, Terminal and other apps.

## Build and run

Requires macOS with the Command Line Tools and Rust.

```sh
make app
open Rustkey.app
```

macOS asks for Accessibility permission; grant it in System Settings → Privacy &
Security → Accessibility, then relaunch the app. Type `vieejt` in TextEdit and it
reads `việt`.

The app is ad-hoc signed, so a rebuild may require granting Accessibility again.

macOS can disable the tap under load or on a user-session switch. Rustkey notices within a second, re-enables or rebuilds the tap, and drops the half-typed word. Revoking Accessibility while it runs stops the tap at once instead of leaving the keyboard hanging, and granting it again brings typing back.

## Menu bar and Settings

Rustkey shows `VI` or `EN` for the frontmost app. Terminals, IDEs and Adobe
apps start in English; choosing a language in the menu remembers it for that
app, and Option+Z toggles the current app. The menu also holds Settings and
Quit, and shows a lock with a hint while Secure Input is on.

Settings holds the default language (for apps without a remembered mode) and
the tone style (Old `hòa` / New `hoà`); both are remembered across launches.

## Privacy

Rustkey never logs typed characters, never uses the clipboard and never opens
a network connection. Only the word currently being typed and the words you
have learned are held in memory. It stores the words you Escape-roll back, one
per line, in `~/Library/Application Support/Rustkey/learned_words.txt`; nothing
is sent anywhere, and Settings shows the count and can clear the list. The other
preferences are the language per app (by bundle ID), the default language and
the tone style. When Secure Input is enabled, every key passes through
untouched, the word buffer is dropped and nothing is learned.

## Layout

- `rust/engine` — the pure engine: Telex transforms, tone placement, word buffer.
  No OS code, no dependencies beyond `std`.
- `rust/ffi` — the C ABI bridge; all key mapping and pass/replace decisions.
- `macos` — the Swift shell: event tap and text injection.

## English words

An English word is restored to the keys you typed when the word ends. The engine
checks the built-in list (`text`, `expect`, `window`) first, then whether the
rendering is a valid Vietnamese syllable: `build` and `script` render strings no
Vietnamese syllable allows, so they come back as typed. A Vietnamese word keeps
its rendering, and your own Space or Enter still reaches the app. The list is
`rust/engine/data/english_words.txt`, compiled into the engine.

An English word that both looks like valid Vietnamese and is not on the list
still needs Escape — and once you press Escape, the word is remembered and
stays English from then on.

## Abbreviations

A shortcut from the built-in list expands when the word ends: `vn` becomes
`Việt Nam`, `ny` becomes `người yêu`, `mn` becomes `mọi người`. The list is
`rust/engine/data/abbreviations.tsv`. Words that are not shortcuts are left
alone, and an exact shortcut wins over auto-restore.

## Injection strategies

The frontmost app's bundle ID decides how the replacement is injected:

| App | Strategy |
|---|---|
| Chrome, Cốc Cốc, Edge | select the current word, then retype it |
| Terminal, Cursor | keys 5 ms apart (backspaces and characters) |
| Adobe apps | keys 20 ms apart |
| everything else (TextEdit, Word, …) | fast |

A replacement that would pace past 100 ms falls back to the fast path, so one key
cannot freeze the tap. Every event is posted to the app that was frontmost when the
key arrived, and marked so the tap never reprocesses it. `make test-shell` checks
the bundle-ID mapping and the decision-path budget.

## Editing

Backspace removes one visible letter at a time. A composed letter (`â`, `ơ`, `đ`)
and the tone that belongs to it go together; Escape restores the raw keys still
typed.

## Limitations

The keycode table assumes the US keyboard layout. Other layouts are not supported
yet: a keycode is still mapped to its US letter, so the engine may transform a
character the user did not type. Uppercase typing also passes through
untransformed until the engine's case handling lands.
