---
type: gotcha
title: Telex tone placement
description: Where the tone mark goes, and why a leading tone key stays a letter.
tags: [telex, tone, vietnamese]
---

# Telex tone placement

Symptom: a word like `hoangf` renders wrong, or words such as `sach` lose their first letter when tone handling changes.

Cause: placement is several rules, not one. An accented nucleus takes the tone (`ê`/`ơ`, then `â`/`ă`/`ô`, then `ư`); a closed syllable marks its last vowel (`hoàng`, `huỳnh`, `việt`); only an open two-vowel `oa`/`oe`/`uy` differs between old style (`hòa`, `khỏe`) and new style (`hoà`, `khoẻ`). In Telex a leading `s`/`f`/`r`/`x`/`j` is a letter, not a pending tone: `sach` is a word and `sachs` is `sách`. Holding a leading tone key to support tone-before-vowel would corrupt every such word until syllable validation exists (PRD §5.2, §6.2).

Fix: keep the order of the checks in `rust/engine/src/tone.rs` and pin each rule with a row in `rust/engine/tests/corpus/telex_cases.tsv`.

How to detect: add a corpus row and run `cargo test --manifest-path rust/engine/Cargo.toml --test telex_corpus`.
