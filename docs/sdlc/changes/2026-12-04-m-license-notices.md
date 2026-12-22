# The app carries its licence and notices

## Why

**Request (verbatim):** "fix all items, except 7 as accepted" — audit item 5: ship ATTRIBUTION.md and LICENSE inside the app bundle and link them from Settings → About, and record the provenance of `english_words.txt` and `abbreviations.tsv` in ATTRIBUTION.md.

Rustkey compiles in word lists taken from Gõ Nhanh (BSD 3-Clause), whose licence requires a binary to reproduce its notice, and it is itself GPL v3, which asks that a copy of the licence travel with the program. Today both files live only in the repository: someone who installs the app from the DMG or Homebrew gets neither. Two other data files compiled in, `english_words.txt` and `abbreviations.tsv`, name no source at all, so nobody can tell whether they need a notice.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| `scripts/build.sh` copies `LICENSE` and `ATTRIBUTION.md` into `Contents/Resources` unchanged | Generating a notices file; embedding the text in Swift | One source of truth; the copies stay byte-identical to the repository's |
| Settings → About's License row and a new Acknowledgements row each open their bundled file in the user's default text viewer (`NSWorkspace.open`) | Showing the text in a new window or sheet | No new screen to design or test; the files are long plain text |
| A row whose file is missing from the bundle (a development build run from Xcode-less `swiftc`) is shown without its button | Hiding the row; an error alert | The licence name still reads; nothing to click that would fail |
| ATTRIBUTION.md records `english_words.txt` and `abbreviations.tsv` as written for Rustkey, under its own licence | Leaving them unlisted | Their commits (d14debd, 54e760b) and records cite no source; saying so settles the question |

## Acceptance criteria

- **AC-001** Given a built app, then `Contents/Resources/LICENSE` and `Contents/Resources/ATTRIBUTION.md` exist and are identical to the repository's files.
- **AC-002** Given a bundle that holds the notice files, then About's License and Acknowledgements rows each resolve to their file's URL inside that bundle; given a bundle without them, then each resolves to nothing.
- **AC-003** Given ATTRIBUTION.md, then it names `rust/engine/data/english_words.txt` and `rust/engine/data/abbreviations.tsv` and says where they come from.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | scripts/test-notices.sh | `sh scripts/test-notices.sh` |
| AC-002 | macos/Tests/AboutNoticesTests.swift › noticesResolveInsideTheBundle | `mkdir -p rust/target && . ./scripts/swift-sources.sh && swiftc -O macos/Sources/App/AboutNotices.swift $test_support macos/Tests/AboutNoticesTests.swift -o rust/target/about-notices-tests && rust/target/about-notices-tests` |
| AC-003 | scripts/test-notices.sh | `sh scripts/test-notices.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README "Menu bar and Settings"; design-system.md About tab; ATTRIBUTION.md
- [x] The change's record links the PRD section it implements — [prd.md §7.4](../prd.md#74-menubar--settings) (MenuBar + Settings) and §10 (build and distribution)
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — partly: `make app` built and signed the bundle (`codesign --verify --strict` passes) with both notices read-only and identical to the repository's; clicking the About rows was not tried, since launching a second copy would quit or replace the Rustkey you have running

## Review

- **Recommended and chosen:** UI (the diff touches `macos/Sources`); chosen by the trigger list, not asked (low risk). Code and security did not fire (no public surface, 2 source files).
- **Verdicts:** UI → `.sdlc/.work/findings/2026-12-04-m-license-notices/ui-reviewer-r1.md` → PASS
- **Fixed:** U-1 (TextEdit could save into the signed bundle): `build.sh` makes both copies read-only, checked by `scripts/test-notices.sh`; U-3/U-4 README and design-system wording; U-5 "Acknowledgments" spelled the US way; U-6 ATTRIBUTION.md's intro; U-7 the row's text moved to `AboutInfo`; U-8 VoiceOver hint "Opens in TextEdit"
- **Tickets:** U-2 — a notice that fails to open does nothing visible
- **Drift and manual checks:** deviations for the TextEdit opener, `scripts/test-login-item.sh` (its Settings build lists the new file) and the read-only check added to `test-notices.sh` (re-red at Base); About rows not clicked by hand (see Definition of Done)

## Must never break

- About still shows the version, the licence name, the source link and the update check.
- Opening a notice makes no network request (Constitution: privacy).
- The build still signs: the new resources are inside the sealed bundle.

## Failure modes

- A notice file missing from the bundle → AC-002: the row shows the name with no button.

## Out of scope

- Notices for Rust crates: the engine and FFI use the standard library only.
