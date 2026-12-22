# A shortened replacement never starts in the middle of a character

## Why

**Request:** "go ahead", on the follow-up left by the review of #85 (docs/sdlc/changes/2026-12-07-m-smooth-caret.md): check abbreviations saved in decomposed (NFD) form under the trimmed path.

**Proof:** a user abbreviation whose expansion is stored decomposed, `ab` → `a` + U+0301 + `bc`, shares the scalar `a` with the shown `ab`, so the engine reports `kept` 1. `InjectionStrategy.edit` then sends 1 deletion and a tail that starts with a lone U+0301. Per-character apps (Terminal, Cursor, Adobe) post that accent as its own event, apart from the `a` it belongs to.

**Root cause:** `edit` cuts `text` at a Unicode-scalar count, and nothing keeps that cut on a character (grapheme) boundary of `text`. prd.md §7.2 (TextInjector).

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The shell moves the cut back to the start of the character it falls in | Normalizing expansions to NFC in the engine; a combining-mark table in Rust | Swift already knows grapheme boundaries, which cover every combining mark and joiner; the engine stays free of Unicode tables, and the user's expansion is kept as they wrote it |

## Acceptance criteria

- **AC-001** Given a replacement whose kept prefix ends inside a character of the new text (`a` + U+0301 + `bc` with 1 kept), when the shell shortens it, then it keeps only whole characters: it deletes from the start of that character and retypes it (2 deletions, `a` + U+0301 + `bc`; `ab` + U+0301 + U+0323 + `c` with 2 kept → 2 deletions, `b` + U+0301 + U+0323 + `c`).

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/InjectionStrategyTests.swift › editFailures | `. ./scripts/swift-sources.sh && swiftc -O $injection_strategy_sources macos/Tests/InjectionStrategyTests.swift -o /tmp/rustkey-strategy-tests && /tmp/rustkey-strategy-tests` |

## Must never break

- A precomposed replacement is still shortened as before (`vie` + `e` → 1 deletion, `ê`; the other `editFailures` cases).
- Chromium's select-then-retype still retypes the whole word.

## Out of scope

- Normalizing abbreviation expansions to NFC.

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — CHANGELOG (Unreleased); README's injection section already says only whole changed letters are retyped
- [x] The change's record links the PRD section it implements — ## Why: prd.md §7.2
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — n/a: reproducing it needs an NFD expansion pasted into the Abbreviations sheet and a real key press in Terminal; `editFailures` checks the injected scalars exactly

## Review

**What fired:** UI (the diff touches `macos/Sources/**`). Code and Security did not (no public surface, low risk).

**UI review (`sdlc:ui-reviewer`), round 1: PASS.** It confirmed the cut lands on a grapheme boundary for combining marks, ZWJ emoji, flags and Hangul jamo, and that precomposed text and Chromium's whole-word path are unchanged.
- Medium (test gap): `editFailures` compared `String`s, which treat NFC and NFD as equal, so a regression that normalized the tail would pass. Fixed: the test compares the injected Unicode scalars.

**Drift:** CHANGELOG.md (deviation logged).
