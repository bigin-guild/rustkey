---
type: gotcha
title: Raw key positions are character indices
description: Byte offsets panic when a string holds a multi-byte character
---

# Raw key positions are character indices

The engine records where each typed key sits in the word buffer. Those positions must be character indices, not byte offsets: `String::len()` counts bytes, and `String::remove(i)` panics when `i` lands inside a multi-byte character (`🙂` is four bytes, `é` two).

- Keep the buffer as `Vec<char>` and index it with `len()`-derived positions.
- If it stays a `String`, map a character position through `char_indices()` before removing or slicing.
- Test a buffer edit after a non-ASCII key. The shell's US keycodes hide the bug, but the engine's public API accepts any printable character.
