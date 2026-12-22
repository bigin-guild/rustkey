---
type: gotcha
title: A Telex undo and an English double letter are the same keys
description: Why the word-end restore keeps every typed key, and how to measure a restore rule
---

# A Telex undo and an English double letter are the same keys

`carr` (undo the hỏi, meaning `car`) and `mass`, `different` or `results` (a real double letter, adjacent or not) are the same key sequence: a tone key pressed while its tone is already set. The engine can't tell them apart from the keys alone.

Dropping every undo key at word end (`49664d8`) cost 11,456 of Gõ Nhanh's 100k English words a letter while every hand-picked corpus row passed. So a doubled tone key keeps the typed keys unless only the spelling without it is a common English word (`worrk` → `work`, `carr` → `car`, `mass` stays), and of three tone keys in a row one always goes (`passs` → `pass`).

The owner's rule since 2026-12-22 for every other undo: one more press gives back what was typed before the change, and the word ends as the screen shows it.

- A third `a`, `e`, `o` or `d` in a row always goes (`aaa` → `aa`, `dddi` → `ddi`, `DDDL` → `DDL`, `beeep` → `beep`), except in a word on the 10,000 common English words (`ieee`). Until then the key went only when the shorter spelling was a dictionary word.
- A second `w` that takes a horn or breve off, and a Quick final consonant pressed again, end as shown unless the typed keys are on the 100k list (`tuww` → `tuw`, `tahh` → `tah`; `powwow`, `agg` stay).
- A Quick Telex pair undone by a third key, and `ww` to start a word, end as shown unless the typed keys are a common English word (`ccc` → `cc`, `tttooi` → `ttôi`).
- Only a run that ends on its undo counts: a fourth key marks again, and the word ends as shown unless its keys are on the 100k list (`coooongs` → `coống`, `awww` → `ăw`; `aaaa` stays `aaaa`). "The middle key of three goes" is for tone keys only; on a doubled key it turned four keys into three.
- The key dropped is the one before the undo key, compared ignoring case, as the screen does (`DDdl` → `Ddl`).

The records: `docs/sdlc/changes/2026-12-22-s-caps-stroke-undo.md`, `2026-12-22-s-word-end-follows-screen.md`, `2026-12-22-s-quick-undo-as-shown.md`.

When the undone spelling is a short word that can't be typed any other way (`as` renders á, `of` renders ò) and the typed keys are also a common word (`ass`, `off`), the undo wins: drop the typed word from the English lists, and the English word is typed with its letter once more (`asss`, `offf`). The user accepted that trade on 2026-12-13 (`docs/sdlc/changes/2026-12-13-s-ass-undo-gives-as.md`). Don't make it a frequency rule: that also turns `marry` into `mary`.

After a tone key undoes its tone (`ss` → s), the rest of the word is plain letters until a Backspace, so `minissforum` types `minisforum`. Only tone keys lock the word: `ooo` → oo is Vietnamese too, typed before a tone in loanwords (`booongs` → boóng, `sooocs` → soóc), and locking after it broke 7 of Gõ Nhanh's Vietnamese pairs.

Before changing a word-end rule, run the 100k English and 22k Vietnamese lists from Gõ Nhanh's `core/tests/data/` through the engine and compare with the previous commit: a few corpus rows can't show a rule's cost across a language.
