---
type: gotcha
title: English list collisions
description: Why the English word list drops entries that render a Vietnamese word.
tags: [auto-restore, english, vietnamese]
---

# English list collisions

Symptom: a Vietnamese word whose Telex keys are also an English word comes back as the English word when the word ends — `max` for `mã`, `this` for `thí`, `tree` for `trê`.

Cause: auto-restore checks the English list before the syllable rule (prd.md §6.1), so an entry that renders a real Vietnamese syllable (one on the Viet74K list) always wins. The rendering alone cannot decide: `text` renders `tẽt` (not a word) while `tree` renders `trê` (a catfish). Each collision is a frequency decision.

Fix: drop an entry whose rendering is a common lexical Vietnamese word, and pin the Vietnamese side with an AC-003 row in `rust/engine/tests/corpus/auto_restore_cases.tsv`. When an entry stays, add it to `ALLOWED_REAL_SYLLABLES` in `rust/engine/src/auto_restore.rs` with the reason; `every_list_entry_is_triaged` fails on any untriaged entry.

How to detect: add a corpus row and run `cargo test --manifest-path rust/engine/Cargo.toml --test auto_restore_corpus`; a new English entry makes the lib test `every_list_entry_is_triaged` fail until it is triaged.
