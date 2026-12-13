# Attribution

This file says where the data in Rustkey's engine and tests comes from. It ships inside the app (`Rustkey.app/Contents/Resources/ATTRIBUTION.md`, opened from Settings → About → Acknowledgments), because the licenses of the projects below require their notices to travel with the copies.

## Rustkey's own data

`rust/engine/data/english_words.txt` (the English words Rustkey restores as typed) and `rust/engine/data/abbreviations.tsv` (the built-in shortcuts) were written for Rustkey and are covered by its own license, the GNU GPL v3.0 in `LICENSE`.

The sections after this one cover data copied from other projects.

## GõViệt

`rust/engine/tests/corpus/goviet_english_restore.tsv` is copied from https://github.com/nguyenrot/goviet, `rust/engine/tests/corpus/english_restore.tsv`.

```text
MIT License

Copyright (c) 2026 Nguyen Pham Ky

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Gõ Nhanh

`rust/engine/tests/corpus/english_common_words.tsv` is taken from https://github.com/khaphanspace/gonhanh.org, `core/tests/data/english_100k.txt`.
`rust/engine/data/english_common_10k.txt` is the first 10,000 lines of the same file, letters-only entries kept, without `ass` and `off`, so `ass` and `off` in Telex undo the tone on `as` and `of`.
`rust/engine/data/english_100k.txt` is the whole file, letters-only entries kept, sorted.

```text
BSD 3-Clause License

Copyright (c) 2025, Gõ Nhanh Contributors

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its
   contributors may be used to endorse or promote products derived from
   this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

## Hồ Ngọc Đức's Vietnamese word list

`rust/engine/data/vietnamese_syllables.txt` is made by `scripts/gen-syllables.py` from `Viet74K.txt` of the Free Vietnamese Dictionary Project's word list by Hồ Ngọc Đức, as published at https://github.com/duyet/vietnamese-wordlist: every syllable of its words written in Vietnamese letters, as letters and a tone digit, plus a few syllables it lacks (Nguyễn, Duẩn, ừm, ưm, ờm, ừa, ùi, chời, ẻ, ẻm, kô) and the other i/y spelling after b, h, k, l, m, s, t and v (kĩ, kỹ).

The word list is distributed under the GNU General Public License. Its notice names no version, so under the license's own terms ("If the Program does not specify a version number of this License, you may choose any version ever published by the Free Software Foundation") Rustkey takes it under the GNU GPL v3.0, its own license, in `LICENSE`.
