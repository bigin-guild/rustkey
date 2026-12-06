#!/usr/bin/env python3
"""Writes rust/engine/data/vietnamese_syllables.txt from Hồ Ngọc Đức's Viet74K.txt.

Usage: python3 -I scripts/gen-syllables.py <path to Viet74K.txt>

Each line is one syllable: its letters with their vowel marks (ă â ê ô ơ ư đ)
but no tone, then the tone as a digit (0 none, 1 sắc, 2 huyền, 3 hỏi, 4 ngã,
5 nặng), so the old and new tone placements (hòa, hoà) are one entry.
Viet74K: https://github.com/duyet/vietnamese-wordlist (GNU GPL; ATTRIBUTION.md).
"""

import re
import sys
import unicodedata
from pathlib import Path

OUTPUT = Path(__file__).resolve().parent.parent / "rust/engine/data/vietnamese_syllables.txt"

TONES = {"\u0301": "1", "\u0300": "2", "\u0309": "3", "\u0303": "4", "\u0323": "5"}
LETTERS = re.compile(r"^[abcdeghiklmnopqrstuvxyăâđêôơư]+$")

# Syllables Viet74K lacks: names, and common spoken and chat words.
EXTRA = ["nguyễn", "duẩn", "ừm", "ưm", "ờm", "ừa", "ùi", "chời", "ẻ", "ẻm", "kô"]

# After these consonants a lone i is written with i or y (kĩ, kỹ; lí, lý), and
# the word list often has one spelling only.
I_OR_Y = re.compile(r"^(b|h|k|l|m|s|t|v)([iy])([0-5])$")


def key(syllable):
    tone = "0"
    kept = []
    for ch in unicodedata.normalize("NFD", syllable.lower()):
        if ch in TONES:
            tone = TONES[ch]
        else:
            kept.append(ch)
    letters = unicodedata.normalize("NFC", "".join(kept))
    return letters + tone if LETTERS.match(letters) else None


def main(path):
    syllables = set()
    with open(path, encoding="utf-8") as words:
        for line in words:
            for part in re.split(r"[^\w]+", line.strip()):
                if part and (k := key(part)):
                    syllables.add(k)
    for word in EXTRA:
        k = key(word)
        if k is None:
            sys.exit(f"{word} is not written in Vietnamese letters")
        syllables.add(k)
    for k in list(syllables):
        if match := I_OR_Y.match(k):
            initial, vowel, tone = match.groups()
            syllables.add(initial + ("y" if vowel == "i" else "i") + tone)
    OUTPUT.write_text("".join(f"{s}\n" for s in sorted(syllables)), encoding="utf-8")


if __name__ == "__main__":
    main(sys.argv[1])
