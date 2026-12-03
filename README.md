# Rustkey

Vietnamese input for macOS: a pure-Rust Telex engine and a Swift shell that taps
keys and injects the transformed word, so there is no underlined composition and
no raw keys left behind. This milestone types Vietnamese in TextEdit.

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

## Privacy

Rustkey never logs typed characters, never stores typed text, never uses the
clipboard and never opens a network connection. Only the word currently being
typed is held in RAM. When Secure Input is enabled, every key passes through
untouched and the word buffer is dropped.

## Layout

- `rust/engine` — the pure engine: Telex transforms, tone placement, word buffer.
  No OS code, no dependencies beyond `std`.
- `rust/ffi` — the C ABI bridge; all key mapping and pass/replace decisions.
- `macos` — the Swift shell: event tap and text injection.

## Limitations

The keycode table assumes the US keyboard layout. Other layouts are not supported
yet: a keycode is still mapped to its US letter, so the engine may transform a
character the user did not type. Uppercase typing also passes through
untransformed until the engine's case handling lands.
