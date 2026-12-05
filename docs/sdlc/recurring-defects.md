# Recurring defects

One line per defect: what it looks like, then the severity.

- **Shell never initializes the FFI engine:** the event tap starts without the init call, so every key passes through while the unit tests (which init themselves) stay green. High.
- **A global key tap consumes a key with no work to do:** Escape (or any owned key) is swallowed even when nothing needs restoring, breaking that key system-wide. High.
- **Paced work in the key path without a bound:** per-key sleeps sized for short words exceed the latency budget and freeze the tap on a long replacement; every paced path needs a total bound and a measurement. High.
- **Backspace tone rule keyed on a missing target:** a pending tone (`qu` + a later consonant) is dropped when a consonant goes; clear only when the removed letter carried the tone. High.
- **Derived state loses provenance:** reconstructing raw keys from the rendered word drops consumed or overridden keys; keep the typed keys and remove only the deleted ones. High.
- **Byte index used as a char index:** `String::len()`/`remove` on a buffer holding a multi-byte character panics. High.
- **An English list entry that renders a real Vietnamese word overrides it at word end:** `max` typed for `mã` comes back as `max`; triage every entry against a Vietnamese-word check, not only the syllable table. High.
- **A Telex escape read as an invalid syllable:** `xooong` renders the loanword `xoong`, but the raw-keys restore fires because `oo` is not in the rhyme table. High.
- **An observer reads a `@Published` property inside its own sink:** `willSet` still holds the old value, so a menu-bar title or label shows the previous state; build from the emitted element. High.
- **A test seeds global state through the same setter it tests:** the write and the read share a path, so removing the setter still passes; reset the state between the write and the read. Medium.
- **A frontmost-app observer trusts the app's own window:** opening Settings reports the app's own bundle ID, so the mode switches away from the user's app; ignore `Bundle.main.bundleIdentifier` in the mode tracking. High.
- **An event-tap shortcut consumes only the first press:** autorepeats fall through and leak the key into the app; consume every matching event and gate only the action on the repeat flag. High.
- **A modifier-tap shortcut trusts the tap's view of "nothing in between":** fn chords arrive as system-defined or mouse events the keyDown-only tap never sees, so the release toggles; listen to every input that can complete a chord, and reset the state when the tap is disabled. High.
- **A privacy test reads the request, not the wire:** asserting `URLRequest.allHTTPHeaderFields` misses headers the HTTP stack adds (`Accept-Language` from the Mac's languages); pin them and check the raw bytes on a loopback server. High.
- **A shell lookup that fails open:** `[ -n "$(cmd)" ]` or `if cmd > /dev/null 2>&1` reads a failed lookup (network, auth, missing tool) as "nothing there", so a refusal is skipped; assign the output on its own line under `set -e`, and treat only the "not found" answer as absent. Medium.
- **A one-time automatic action fails silently or retries forever:** a first-launch step (registering a login item, a migration) behind `try?` neither tells the user nor stops retrying, so a later launch undoes the user's own choice; mark it tried before the attempt and show the refusal. High.
- **A Settings pane changes height without refitting the window:** a `fixedSize`, non-scrolling pane that gains or loses rows on a state change is clipped; every published value that changes the pane's rows refits the window on the next main-queue turn. High.
- **A file-backed store swallows write errors:** the UI count and the engine set claim persistence the file lacks; commit memory only after a successful write, and make Clear durable (empty the file atomically). High.
- **The shell re-parses what the engine parsed:** Swift splits a file or list itself (CRLF as one `Character`, a blank tab line, text after a NUL that a C string hides), so the list shown and saved differs from what the engine validated; parse once in the engine, pass bytes with a length, and split only its normalized output. High.
- **A fallback after a bad user file overwrites that file on the next edit:** loading falls back to defaults and the next save writes the defaults over the user's own text; keep the bad file (as a backup that never replaces an older one) before the first save. High.
- **One field holds both a lasting problem and a short-lived notice:** a refused entry replaces "file unreadable" or "not saved", and dismissing the notice clears both; keep the lasting problem in its own owner and restore it when the notice goes. High.
- **A display-only transform leaks into what the shell stores:** the shell saves the text it shows (a sentence capital, a case change) where the engine matches the keys typed, so the saved word never matches again, often only after a relaunch; have the engine hand the shell the stored form, and test the round trip through a fresh engine. High.
