# Settings → About checks for updates

## Why

**Request (verbatim):** "add homebrew install, check for update". This change is the update-check half; Homebrew shipped in `2026-12-04-m-homebrew-install`. Users need to know when a newer Rustkey exists without watching the repository. prd.md §9 sets the privacy promise this has to fit.

Constitution §III forbade any network connection. The owner chose (2026-12-04): a "Check for Updates…" button in Settings → About. Only when clicked, it fetches the latest release version from api.github.com, sending nothing about the user, and §III is amended to allow exactly this one user-started request.

## Decisions

| Decision | Chosen | Ruled out | Why |
|---|---|---|---|
| When it checks | Only when the user clicks "Check for Updates…" | A background or daily check | The owner chose it; nothing leaves the Mac unless the user asks |
| The request | One HTTPS `GET https://api.github.com/repos/bigin-io/rustkey/releases/latest`, `Accept: application/vnd.github+json`, `User-Agent: Rustkey` (GitHub refuses a request without one), 15 s timeout, an ephemeral `URLSession` (no cookies, no cache) | Sparkle; sending the installed version | No dependency; the comparison happens on the Mac, so the request carries nothing about this install |
| What is read from the reply | `tag_name` only, `v<major>.<minor>.<patch>` | `html_url` or other fields | The download link is built from the parsed version, so nothing from the network becomes a URL as-is |
| The result | "Checking…"; "Rustkey 0.1.0 is the latest version."; "Rustkey 0.2.0 is available." with a "Download" link to `https://github.com/bigin-io/rustkey/releases/tag/v0.2.0` and the line "Installed with Homebrew? Run brew upgrade --cask rustkey."; "Couldn't check for updates. Try again later." | An alert | It stays in the About pane next to the version it compares against |
| Where the logic lives | `macos/Sources/App/UpdateCheck.swift`: `UpdateChecker` (an `ObservableObject` taking the fetch as a closure) and the version parsing | Code inside `AboutPane` | The shell's tests drive it with a fake fetch, so no test touches the network |
| §III | Amended: the shell MAY make the one request above when the user starts it; nothing else opens a connection | — | The owner chose it |

## Acceptance criteria

- **AC-001** prd.md §9: Opening Settings or the About tab makes no request; the only request is made when "Check for Updates…" is clicked.
- **AC-002** prd.md §9: The request is one GET to `https://api.github.com/repos/bigin-io/rustkey/releases/latest` with `User-Agent: Rustkey`, carrying no body, cookies or other identifying headers.
- **AC-003** When the latest release's version is newer than the installed one, About shows "Rustkey <latest> is available." with a "Download" link to that release's page and the Homebrew line; when it is the same or older, "Rustkey <installed> is the latest version."
- **AC-004** A network error, a non-200 reply, a reply without a valid `tag_name`, or an installed version that can't be read shows "Couldn't check for updates. Try again later.", and the button works again.
- **AC-005** While a check runs, About shows "Checking…" and the button is disabled, so one click makes one request.
- **AC-006** manual: constitution §III, README's privacy section and prd.md §9 state the one request, when it happens and what it carries; the real button against GitHub reports v0.1.0 as the latest.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/UpdateCheckTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-update-tests && /tmp/rustkey-update-tests` |
| AC-002 | macos/Tests/UpdateCheckTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-update-tests && /tmp/rustkey-update-tests` |
| AC-003 | macos/Tests/UpdateCheckTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-update-tests && /tmp/rustkey-update-tests` |
| AC-004 | macos/Tests/UpdateCheckTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-update-tests && /tmp/rustkey-update-tests` |
| AC-005 | macos/Tests/UpdateCheckTests.swift › main | `cargo build --release --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/App/MenuContent.swift macos/Sources/App/SettingsView.swift macos/Sources/App/UpdateCheck.swift macos/Tests/UpdateCheckTests.swift -L rust/target/release -lrustkey_ffi -framework AppKit -framework SwiftUI -o /tmp/rustkey-update-tests && /tmp/rustkey-update-tests` |
| AC-006 | manual | Documents, checked by reading them; the live check needs GitHub and the built app |

## Must never break

- The engine and the key path open no connection; only the About button does, and only when clicked.
- Typed text, learned words and settings never leave the Mac.
- Settings is still built only when opened (the memory budget, constitution §IV).

## Failure modes

- Untrusted input: the reply is parsed for `tag_name` only and validated as `v<n>.<n>.<n>`; the download link is built from that, never taken from the reply (AC-003, AC-004).
- No network, a timeout or a GitHub error leaves Rustkey working and says so (AC-004).

## Out of scope

- Downloading or installing the update.
- Automatic or scheduled checks.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — constitution §III (v1.4.0), README Privacy and prd.md §9 state the one request, its exact headers, that GitHub sees the IP address, and that a proxy sees the connection; design-system.md covers the Updates section
- [x] The change's record links the PRD section it implements — AC-001 and AC-002 cite prd.md §9
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — in the built app, a real mouse click on "Check for Updates…" against GitHub showed "Rustkey 0.1.0 is the latest version.", and the window grew to fit

## Review

- **Fired and ran:** the UI review, because the diff touches `areas.ui` (`macos/Sources/**`). It ran without asking, as low risk allows. Code and security reviews did not fire: low risk, no public surface, and the reply reaches no shell, file path or database.
- **Round 1:** ui-reviewer r1 → `.sdlc/.work/findings/2026-12-04-m-update-check/ui-reviewer-r1.md` → **FAIL, one high.**
  - **UI-1 (high):** URLSession added `Accept-Language` from the Mac's preferred languages (`en-GB,en-US;…`, or `vi-VN` on a Vietnamese Mac). That broke the amended §III and AC-002. The test missed it because it read only the headers set on the request.
    - Fix: `Accept-Language: en` is pinned on the request.
    - A new test serves the request on a loopback socket and checks the bytes on the wire against an allowlist. It failed with the leaked value before the fix.
  - **Also fixed in that round:**
    - UI-2 (medium): the docs list the exact headers and say GitHub sees the IP.
    - UI-3 (medium): VoiceOver announces "Checking…" and the result.
    - UI-4 (low): the Download link reads "Download Rustkey <version>".
    - UI-5 (low): the Homebrew line is selectable.
    - UI-7 (low): a session is made per click and closed after its request.
- **Round 2:** ui-reviewer r2 → `ui-reviewer-r2.md` → **PASS.**
  - UI-1 is gone across its class. It was confirmed on the wire with the Mac's languages set to `vi-VN, fr` and a planted cookie: only `Host`, `Accept`, `Accept-Language: en`, `Connection`, `Accept-Encoding` and `User-Agent: Rustkey` arrive.
  - Its doc findings are fixed:
    - UI-8: the docs describe the HTTP stack's headers for HTTP/1.1 and HTTP/2.
    - UI-9: README says a proxy sees the connection.
    - UI-11: prd.md §9 lists `Accept`.
- **Found by hand before review:** the result line was clipped, because the window kept the idle pane's height. `SettingsWindowController` now refits the window on each status change. A test proves the window grows to the pane's height.
- **Tickets:**
  - **UI-6:** checking again after "available" shrinks the window while checking, then grows it.
  - **UI-10:** the wire test folds headers into a dictionary, so it would not notice a header sent twice.
- **AC-006 (manual):**
  - constitution §III (v1.4.0), README Privacy and prd.md §9 were read against the code.
  - The live check in the built app reported v0.1.0 as the latest.
- **Drift:** the test file changed twice after its red step, for the window refit and for UI-1, UI-3 and UI-4. Each time it was re-proven failing at `33299ba` and logged as a deviation.
- **Lessons filed:** [knowledge/gotchas/urlsession-implicit-headers.md](../../../knowledge/gotchas/urlsession-implicit-headers.md), and one recurring defect.
