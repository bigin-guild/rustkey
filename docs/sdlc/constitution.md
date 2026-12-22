<!-- sync v1.7.0 (2026-12-22): amended §III bullet 2 to allow, in RAM only, the last 100 words the user rolled back once with Escape, which the app has held since Escape learns on the second press and the README already states (user-approved 2026-12-22). -->
<!-- sync v1.6.0 (2026-12-10): amended §III: a click on "Update Now" (or its menu item) MAY send one download GET for the offered release's Rustkey.dmg, following GitHub's redirect (user-approved 2026-12-10). -->
<!-- sync v1.5.1 (2026-12-09): §III wording only: the update check sits in Settings → General, not About; the rule is unchanged. -->
<!-- sync v1.5.0 (2026-12-06): amended §III: the update request MAY also be sent at most once every 24 hours while the user has turned on "Check for updates daily" (off by default), and a backup the user saves MAY hold the learned words (user-approved 2026-12-06). -->
<!-- sync v1.4.0 (2026-12-04): amended §III: one user-started update check to api.github.com is the only allowed network request (user-approved 2026-12-04). -->
<!-- sync v1.3.0 (2026-12-04): amended §IV: the RAM budget is a physical footprint under 15 MB idle and while typing, Settings excluded once shown (10 MB is below a bare menu-bar app on macOS 27; user-approved 2026-12-04). -->
<!-- sync v1.2.0 (2026-12-04): amended §III bullet 2 to allow the learned-word set in RAM, which the same section already requires to be stored. -->
<!-- sync v1.1.0 (2026-12-04): amended §IV to scope the 1 ms budget to the key-decision path and exclude bounded, synchronous per-app injection pacing (user-approved 2026-12-04). -->
# Rustkey Constitution

## Core Principles

### I. A pure, portable engine core
- All Vietnamese input logic (Telex/VNI transforms, syllable validation, tone placement, English auto-restore, abbreviations) MUST live in the Rust engine crate.
- The engine crate MUST build and pass `cargo test` on any OS; it MUST NOT depend on macOS APIs, a GUI toolkit, the network, the filesystem or the clock.
- The Swift shell MUST contain no input-transform logic of its own: it captures keys, calls the engine through the C FFI, and injects the result.
- The engine MUST NOT take an external crate dependency without a written reason and a measurement showing it keeps the latency budget.

Rationale: pure logic is fully testable without macOS, so hundreds of Vietnamese edge cases can be proven before a single key is injected, and another platform can reuse the engine later.

### II. Test-first, with data-driven corpora (NON-NEGOTIABLE)
- Every transform rule MUST be proven by a test that failed before the code.
- Vietnamese edge cases MUST be recorded as TSV corpus rows (`input → expected output`), not ad-hoc assertions.
- A word the engine cannot handle correctly MUST be listed in `known_limitations.tsv` with its expected behaviour; it MUST NOT be silently dropped.

Rationale: Telex/VNI correctness is hundreds of small cases (trương, thủy, dưồng, …) that a hand-written test file drifts away from; a corpus stays readable and grows with each bug.

### III. Privacy by default (NON-NEGOTIABLE)
- The engine and shell MUST NOT log typed characters, persist typed text, read or write the clipboard, or open a network connection.
- One exception, started by the user: Settings → General → "Check for Updates…", and, only while the user has turned on Settings → General → "Check for updates daily" (off by default), an automatic check at most once every 24 hours, MAY each send one HTTPS `GET` to `https://api.github.com/repos/bigin-guild/rustkey/releases/latest` with fixed headers (`User-Agent: Rustkey`, `Accept: application/vnd.github+json`, `Accept-Language: en`, and what the system's HTTP stack adds: host and path, `Accept-Encoding`, and HTTP/1.1 or HTTP/2 connection details), no cookies and no body. It MUST carry nothing about the user or the Mac, including values the system would fill in from the Mac's settings; the README says GitHub sees the request's IP address; the comparison with the installed version happens locally. A second exception, also started by the user: a click on Settings → General → "Update Now", or on the menu's "Update to Rustkey <version>", MAY send one HTTPS `GET` to `https://github.com/bigin-guild/rustkey/releases/download/v<version>/Rustkey.dmg`, the URL built from the version the check parsed, and follow GitHub's redirect to its release-asset host, with the fixed headers `User-Agent: Rustkey`, `Accept: application/octet-stream` and `Accept-Language: en` (plus what the system's HTTP stack adds), no cookies and no body; the download is installed only after Apple's code-signature check says it is notarized and signed by the running app's team. No other code, and never the engine or the key path, opens a connection.
- Only the current word, the words the user has learned and the last 100 words the user rolled back once with Escape MAY be held, in RAM; nothing else. The rolled-back words MUST NOT be written to disk.
- Words learned from the user MUST be stored locally under `~/Library/Application Support/`. A backup the user saves from Settings MAY hold a copy of them, in the file the user chooses.
- When Secure Input is enabled, input MUST pass through untouched and MUST NOT be logged.

Rationale: an input method sees every keystroke; users choose an open-source one for exactly this reason, so a single unexpected data flow breaks the product's promise.

### IV. Performance budgets are testable
- Every change touching key handling MUST keep the measured key-decision cost (key capture, engine, FFI result) under 1 ms.
- Deliberate injection pacing that an app requires (for example Terminal or Adobe) is excluded from the 1 ms budget: it MUST stay synchronous with the key so events stay ordered, and MUST be bounded so one key's pacing stays far below the event-tap timeout.
- A change touching the hot path MUST include a measurement (a benchmark or a timed test) showing the 1 ms budget still holds.
- The app's physical footprint (`footprint <pid>`) MUST stay under 15 MB while idle in the menu bar and while typing. Once the Settings window has been shown, AppKit and SwiftUI keep their caches in the process, so that state is excluded; the Settings window MUST be built only when it is opened.

Rationale: the experience target is that the user never thinks about the input method; latency is where that promise is noticed first. A bare AppKit menu-bar app already uses 11 MB on macOS 27, so the memory budget is set just above what a menu-bar app can reach. Pacing is a compatibility cost, not decision latency, and must never freeze input.

### V. Simplicity
Changes MUST be the smallest that meet the acceptance criteria. New abstractions, options, configuration, public exports and dependencies MUST be justified by a current requirement, not a possible future one; an abstraction with a single implementation needs a written reason. Comments MUST explain *why*, never restate the code or its change history; doc comments are for exported API and are one line unless the contract needs more.

### VI. Auto-restore must not corrupt what the user typed
- When it is not certain a word is English, the engine MUST leave the user's original text intact.
- ESC rollback MUST restore the exact pre-transform text of the current word.
- Whole-sentence undo MUST stay off by default.
- A learned word MUST affect only the word it was learned from.

Rationale: a wrong auto-restore costs the user their typing; a missed one costs one keystroke.

## Additional Constraints

- The app is macOS-only; the app is built universal, `arm64 + x86_64` (`scripts/build.sh`). CI runs the engine's commands on Linux, so the engine stays free of platform code.
- Telex and VNI are both required; the old/new tone style is a user setting and MUST be applied consistently by the engine.
- Privacy claims in the README and docs MUST match the code; a new data flow MUST be documented before it ships.
- Code signing uses one stable certificate so the Accessibility permission survives rebuilds; distribution is outside the App Store and MUST be notarized.

## Development Workflow

- The engine's commands MUST pass before a change ships: `cargo test`, `cargo clippy --all-targets -- -D warnings`, `cargo check --all-targets`, `cargo build --release` in `rust/engine` (`verify.py` runs them).
- Every change keeps its record under `docs/sdlc/changes/`; review findings are fixed or ticketed, never silently ignored.
- A breaking change to the engine's public Rust API or its FFI contract MUST be called out in the change file.

## Governance

- This constitution supersedes other practices. A MUST violation blocks a change until it is fixed or the principle is amended.
- Amendments: MAJOR for a principle removed or redefined incompatibly, MINOR for a principle or section added or materially expanded, PATCH for wording. The ratified date stays fixed; the amended date changes.

**Version**: 1.7.0 | **Ratified**: 2026-12-03 | **Last Amended**: 2026-12-22
