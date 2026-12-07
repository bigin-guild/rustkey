---
type: gotcha
title: A Telex undo and an English double letter are the same keys
description: Why the word-end restore keeps every typed key, and how to measure a restore rule
---

# A Telex undo and an English double letter are the same keys

`carr` (undo the hỏi, meaning `car`) and `mass`, `different` or `results` (a real double letter, adjacent or not) are the same key sequence: a tone key pressed while its tone is already set. The engine can't tell them apart from the keys alone.

Dropping the undo key at word end (`49664d8`) cost 11,456 of Gõ Nhanh's 100k English words a letter while every hand-picked corpus row passed. The restore now keeps the typed keys and drops only the middle key of three in a row (`passs` → `pass`); `carr` staying `carr` is in `known_limitations.tsv`.

After a tone key undoes its tone (`ss` → s), the rest of the word is plain letters until a Backspace, so `minissforum` types `minisforum`. Only tone keys lock the word: `ooo` → oo is Vietnamese too, typed before a tone in loanwords (`booongs` → boóng, `sooocs` → soóc), and locking after it broke 7 of Gõ Nhanh's Vietnamese pairs.

Before changing a word-end rule, run the 100k English and 22k Vietnamese lists from Gõ Nhanh's `core/tests/data/` through the engine and compare with the previous commit: a few corpus rows can't show a rule's cost across a language.
