---
paths:
  - "rust/engine/**"
---

# Engine rules

- The crate stays pure `std`: no external dependencies, no OS, network, filesystem or clock access — why: [Rustkey Constitution § I](../../docs/sdlc/constitution.md).
- Prove each transform with a TSV corpus row and a failing test first; add unhandled words to `tests/corpus/known_limitations.tsv` — why: [Constitution § II](../../docs/sdlc/constitution.md).
- Never log keystrokes, persist typed text, touch the clipboard or open a network connection — why: [Constitution § III](../../docs/sdlc/constitution.md).
- A change on the key-handling path includes a latency/RAM measurement — why: [Constitution § IV](../../docs/sdlc/constitution.md).
- The macOS shell holds no transform logic; it calls the engine through the C FFI — why: [Constitution § I](../../docs/sdlc/constitution.md).
- Tone placement order and the leading-tone-key rule stay as pinned by the corpus — why: [Telex tone placement](../../knowledge/gotchas/telex-tone-placement.md).
