# Part plan: 2026-12-08-l-chromium-input-method B4

**Record:** `docs/sdlc/changes/2026-12-08-l-chromium-input-method.md` · **Backlog:** [backlog.md](backlog.md)

On the tap (Rustkey's input source not selected), Chrome, Cốc Cốc and Edge select only the letters that change instead of the whole word, ported from the parked branch `2026-12-08-m-chrome-select-tail`. Spotlight and `com.apple.campo` keep whole word.

## Tasks

1. **Strategy** — AC-017
   - Files: `macos/Sources/Input/InjectionStrategy.swift`, `macos/Tests/InjectionStrategyTests.swift`
   - Test first: the three browsers map to `selectChangedTail`, Spotlight and campo to `selectThenRetype`; the edit keeps the unchanged leading letters and a decomposed letter whole; the budget case keeps the strategy.
   - Then: the `selectChangedTail` case, the mapping split, `edit` treating it like the normal path.

2. **Injector** — AC-006 (tap half)
   - Files: `macos/Sources/Input/TextInjector.swift`, `macos/Tests/TextInjectorTests.swift`
   - Test first: n changed letters post n Shift+Left (no Option, no Backspace) and the tail; nothing to remove posts only the text; Spotlight posts one Option+Shift+Left and the word.
   - Then: `postSelectLeft(flags:)` shared by both select paths.

3. **Docs** — README's Injection strategies table and the input-source section; CHANGELOG "Changed".

4. **By hand** — AC-018: Chrome's address bar with a suggestion, ABC selected, `vieejt` → `việt`.
