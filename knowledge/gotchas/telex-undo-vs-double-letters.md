---
type: gotcha
title: A Telex undo and an English double letter are the same keys
description: Why the word-end restore keeps every typed key, and how to measure a restore rule
---

# A Telex undo and an English double letter are the same keys

`carr` (undo the hỏi, meaning `car`) and `mass`, `different` or `results` (a real double letter, adjacent or not) are the same key sequence: a tone key pressed while its tone is already set. The engine can't tell them apart from the keys alone.

Dropping the undo key at word end (`49664d8`) cost 11,456 of Gõ Nhanh's 100k English words a letter while every hand-picked corpus row passed. The restore now keeps the typed keys and drops only the middle key of three in a row (`passs` → `pass`); `carr` staying `carr` is in `known_limitations.tsv`.

A vowel undoes its circumflex as the last of three (`ee` → ê, `e` → `ee`), not the middle, so `beeep` showed `beep` and restored to `beeep`. That key goes only when the spelling without it is a dictionary English word and the typed keys are not, and only for `a`, `e`, `o`: dropping it always turned `aaa`, `eee`, `oooh` into two letters, and any letter turned `dddi` into `ddi`. Since 2026-12-22 the owner's rule is the opposite, for `a`, `e`, `o` and `d`: the third press always goes, so the word ends as the screen shows it (`aaa` → `aa`, `dddi` → `ddi`, `DDDL` → `DDL`); see `docs/sdlc/changes/2026-12-22-s-caps-stroke-undo.md`. "The middle key of three goes" is for tone keys only: on a doubled key it turned four keys into three (`aaaa` → `aaa`). A Quick key pressed again still ends as the keys (`ccc`, `tttooi`), pinned by the Quick corpora.

When the undone spelling is a short word that can't be typed any other way (`as` renders á, `of` renders ò) and the typed keys are also a common word (`ass`, `off`), the undo wins: drop the typed word from the English lists, and the English word is typed with its letter once more (`asss`, `offf`). The user accepted that trade on 2026-12-13 (`docs/sdlc/changes/2026-12-13-s-ass-undo-gives-as.md`). Don't make it a frequency rule: that also turns `marry` into `mary`.

After a tone key undoes its tone (`ss` → s), the rest of the word is plain letters until a Backspace, so `minissforum` types `minisforum`. Only tone keys lock the word: `ooo` → oo is Vietnamese too, typed before a tone in loanwords (`booongs` → boóng, `sooocs` → soóc), and locking after it broke 7 of Gõ Nhanh's Vietnamese pairs.

Before changing a word-end rule, run the 100k English and 22k Vietnamese lists from Gõ Nhanh's `core/tests/data/` through the engine and compare with the previous commit: a few corpus rows can't show a rule's cost across a language.
