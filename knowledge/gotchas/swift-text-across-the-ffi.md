---
type: gotcha
title: Swift text and the C ABI disagree on lines and NUL
description: CRLF is one Swift Character; a String passed as a C string stops at NUL.
tags: [swift, ffi, parsing]
---

# Swift text and the C ABI disagree on lines and NUL

Symptom: the engine accepts a file and the Settings list shows something else. Example: a CRLF file imports as one garbled row, or text after a NUL is saved without ever being validated.

Cause: two Swift behaviours.
- `"a\r\nb".split(separator: "\n")` returns one piece. `"\r\n"` is a single grapheme `Character`, so it never equals `"\n"`, and `hasSuffix("\r")` never matches either. Rust's `str::lines()` splits it.
- A Swift `String` passed to a `const char *` parameter is a C string, so the C side reads only up to the first NUL byte. Swift itself keeps the whole string.

Fix: parse once, in the engine. Pass bytes with a length (`vietkey_normalize_abbreviations(bytes, len, &line)`), and let Swift split only the engine's normalized output, which is LF-only and has no control characters. When a list built in Swift goes back through the engine, check that it round-trips (`entries(fromParsed:) == list`) before saving.

How to detect: feed a CRLF file, a file with a NUL, a file with a BOM, and a blank line holding a tab through the Swift path. Rust-only tests don't see any of these. See `macos/Tests/AbbreviationsTests.swift`.
