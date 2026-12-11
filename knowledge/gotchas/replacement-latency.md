---
type: gotcha
title: The tap's latency tail is one event per changed letter
description: Replacement keys cost ~4–5 ms per posted event; one event carrying backspaces fails
---

# The tap's latency tail is one event per changed letter

**What the benchmark shows.** On the Intel run (2026-12-06, Rustkey 0.2.0, `bench/results/2026-12-06-MacBookPro16-4/raw/rustkey/run1/latency/latency.csv`), split by what each key did:

| Key | Keys | p50 (ms) | p90 | p99 |
|---|---|---|---|---|
| Plain letter | 690 | 4.7 | 5.0 | 12.1 |
| Word end, punctuation | 212 | 4.7 | 4.9 | 6.4 |
| Tone or mark key (a replacement) | 287 | 12.7 | 22.3 | 26.3 |

The whole p90/p99 tail is replacement keys. Each event the tap posts costs the target app about 4–5 ms. A replacement posts backspaces for the changed tail, then the new text: `viet` + `j` is 2 backspaces and `ệt`, three events. `InjectionStrategy.edit` already retypes only what changed. EVKey replaces the same way and shows the same tail (p99 28 ms). Built-in Telex is an input method, so it changes the text with one call.

**What doesn't work.** One keyboard event whose Unicode string is backspaces then text (`"\u{8}\u{8}ệt"`). AppKit's `NSTextView` and an `NSTextField`'s field editor treat it as one key: one character is deleted and the text is lost (`viet` → `vie`). `\u{7f}` behaves the same. Chrome loses the text too (decisions/input-method-for-chromium.md). Checked with `interpretKeyEvents` on 2026-12-11.

**What would shorten it.** Each option was weighed on 2026-12-11, and the user chose to keep the tail. It stays under ~50 ms and level with EVKey.
- Option+Shift+Left, then the whole word (the Spotlight path, `selectThenRetype`): two events per replacement whatever the word's length. Word boundaries and a selection flash differ per app, so it would need a hand check in each app.
- The input method's single `insertText(_:replacementRange:)` in more apps: this reopens decisions/input-method-for-chromium.md.
