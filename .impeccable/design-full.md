---
name: Rustkey
description: The marketing site for Rustkey, a Vietnamese input method for macOS, where the typing itself is the proof.
colors:
  paper: "oklch(98.4% 0.004 250)"
  paper-2: "oklch(96% 0.006 250)"
  surface: "oklch(99.7% 0.002 250)"
  ink: "oklch(23% 0.014 260)"
  ink-2: "oklch(45% 0.014 260)"
  ink-3: "oklch(52% 0.012 260)"
  line: "oklch(91.5% 0.006 255)"
  line-2: "oklch(86.5% 0.008 255)"
  accent: "oklch(57% 0.185 32)"
  accent-hover: "oklch(53% 0.19 32)"
  accent-ink: "oklch(99.5% 0.006 33)"
  night: "oklch(23% 0.016 260)"
  night-2: "oklch(29% 0.016 260)"
  night-line: "oklch(36% 0.015 260)"
  night-ink: "oklch(96.5% 0.005 260)"
  night-ink-2: "oklch(78% 0.012 260)"
typography:
  display:
    fontFamily: "'Be Vietnam Pro', ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(2.5rem, 5.2vw, 4.6rem)"
    fontWeight: 600
    lineHeight: 1.18
    letterSpacing: "-0.028em"
  headline:
    fontFamily: "'Be Vietnam Pro', ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(1.9rem, 3.6vw, 3rem)"
    fontWeight: 600
    lineHeight: 1.16
    letterSpacing: "-0.025em"
  demo:
    fontFamily: "'Be Vietnam Pro', ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(1.7rem, 4.4vw, 3.6rem)"
    fontWeight: 500
    lineHeight: 1.22
    letterSpacing: "-0.025em"
  title:
    fontFamily: "'Be Vietnam Pro', ui-sans-serif, system-ui, sans-serif"
    fontSize: "19px"
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: "-0.012em"
  body:
    fontFamily: "'Be Vietnam Pro', ui-sans-serif, system-ui, sans-serif"
    fontSize: "17px"
    fontWeight: 400
    lineHeight: 1.6
  label:
    fontFamily: "'Be Vietnam Pro', ui-sans-serif, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 600
    lineHeight: 1.4
    letterSpacing: "0em"
  key:
    fontFamily: "'JetBrains Mono', ui-monospace, 'SF Mono', Menlo, monospace"
    fontSize: "18px"
    fontWeight: 500
    lineHeight: 1
rounded:
  kbd: "7px"
  s: "8px"
  key: "12px"
  m: "14px"
  l: "22px"
  pill: "999px"
spacing:
  gutter: "clamp(20px, 4vw, 40px)"
  section: "clamp(80px, 9vw, 120px)"
  block: "56px"
  wrap: "1180px"
components:
  button-primary:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.accent-ink}"
    rounded: "{rounded.m}"
    padding: "0 22px"
    height: "52px"
  button-primary-hover:
    backgroundColor: "{colors.accent-hover}"
    textColor: "{colors.accent-ink}"
  command-bar:
    backgroundColor: "{colors.night}"
    textColor: "{colors.night-ink}"
    typography: "{typography.key}"
    rounded: "{rounded.m}"
    padding: "6px 6px 6px 18px"
    height: "52px"
  command-copy:
    backgroundColor: "{colors.night-2}"
    textColor: "{colors.night-ink}"
    rounded: "10px"
    padding: "0 14px"
    height: "40px"
  command-copy-done:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.accent-ink}"
  keycap:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink-2}"
    typography: "{typography.key}"
    rounded: "{rounded.key}"
    padding: "0 12px"
    height: "48px"
  keycap-hot:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.accent-ink}"
  kbd-inline:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.kbd}"
    padding: "0.08em 0.42em"
  lang-toggle:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink-2}"
    rounded: "{rounded.pill}"
    padding: "3px"
  lang-toggle-active:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.paper}"
  tag:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink-2}"
    rounded: "{rounded.pill}"
    padding: "3px 9px"
  demo-window:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    typography: "{typography.demo}"
    rounded: "{rounded.l}"
---

# Design System: Rustkey

Scope: this file governs the marketing site in `site/` only; the native macOS app's UI follows `docs/sdlc/design-system.md`.

## Overview

**Creative North Star: "The Typing Proof"**

The site is a calm, precise tool page in the Linear / Raycast register, softened so typing feels effortless: airy cool near-white paper, velvet-slate ink, generous rounded geometry, and one warm vermilion accent that only ever means "a key was just pressed" or "do this now". The centrepiece is a live text field inside a drawn macOS window, with CSS keycaps lighting under it as the keys land, so the product proves itself by typing rather than by screenshots or icons.

Structure comes from whisper-light hairlines and relaxed SemiBold type, not boxes. Sections are open bands on the paper separated by 1px rules; lists of facts, features and install steps hang from a top rule instead of sitting in cards. Display and headline type are set in Be Vietnam Pro at weight 600 with airy line-height so stacked Vietnamese marks (ệ, ặ, ỗ, ữ) breathe cleanly. JetBrains Mono appears only where something is literally typed: keys, commands, file paths. Motion flows smoothly on `--ease-flow` with a gently breathing caret and progressive scroll reveals, while keeping every element visible under `prefers-reduced-motion`.

One soft dark band (night) carries the English-mixing table, and the install command sits on night, so the terminal reads as a terminal. Everything else stays on paper.

**Key Characteristics:**
- One accent, rationed to the caret, the pressed key, the primary action and confirmation states.
- Hairline structure on open paper; the demo window is the only lifted surface.
- Calmer SemiBold (`600`) Be Vietnam Pro display and headline type with generous Vietnamese mark clearance; mono only for literal input.
- Softly rounded keycaps and inline `kbd` drawn in CSS with a thicker bottom edge.
- Fluid `--ease-flow` entrances and scroll reveals with full `prefers-reduced-motion` safety.
- Bilingual by construction: every string exists in Vietnamese and English, and the layout must hold both lengths.

## Colors

An airy, nearly achromatic cool ground (hue 250–260, chroma at most 0.016) with a gentle warm vermilion (hue 32–33) doing all the signalling.

### Primary
- **Caret Vermilion** (accent): the gently breathing caret, the keycap at the moment it is pressed, the primary download button, the copy button once copied, the colour a restored or expanded word settles from, bold words in the demo note, the focus ring and text selection. **Pressed Vermilion** (accent-hover) is its hover state on the button only. **Vermilion Paper** (accent-ink) is the text on any accent fill.

### Neutral
- **Cool Paper** (paper): the airy page ground, the nav (at 84% with blur) and the demo window's title bar.
- **Shaded Paper** (paper-2): inline `code` fills and quiet hover fills (the GitHub nav button).
- **Lit Surface** (surface): the demo window body, keycaps, `kbd`, tags, the language toggle track: anything that should read as an object on the paper.
- **Ink** (ink): headings, primary text, active toggle fill.
- **Second Ink** (ink-2): body copy under headings, nav links, secondary table cells, idle keycap legends.
- **Third Ink** (ink-3): metadata lines, table column heads, small labels, the window title, the header version pill, spent keycaps.
- **Hairline** (line) and **Firm Hairline** (line-2): section and table rules, borders on window and tags; line-2 for the top rule of feature, fact and step lists, keycap borders, and the closing rule above the final call to action.
- **Night** (night, night-2, night-line, night-ink, night-ink-2): the command bar and the English-mixing band, with night-2 for buttons and `kbd` on night, night-line for rules on night, and the two night inks for text.

### Named Rules
**The One Signal Rule.** Vermilion marks input and action only: caret, pressed key, primary button, confirmation, focus. It is never a heading colour, a section fill, or decoration.

**The Night Is a Terminal Rule.** Night surfaces hold commands and the one data band that shows keys becoming words. Don't use night as a generic contrast section.

## Typography

**Display Font:** Be Vietnam Pro (with ui-sans-serif, system-ui), self-hosted, weights 400–800, Vietnamese subset.
**Body Font:** Be Vietnam Pro.
**Label/Mono Font:** JetBrains Mono (with ui-monospace, SF Mono, Menlo), weights 400 and 500.

**Character:** A Vietnamese-drawn grotesque used at relaxed SemiBold (`600`) for calm statements and regular (`400`) with open `1.65` leading on intros for comfortable reading; mono stays out of the way until a key or command appears.

### Hierarchy
- **Display** (600, clamp(2.5rem, 5.2vw, 4.6rem), 1.18, -0.028em): the hero headline, max 20ch (18ch in English). The closing statement uses the same voice at 600, clamp(2rem, 4.6vw, 3.8rem), line-height 1.16, -0.028em; the Telex & VNI feature lead at 600, clamp(2.2rem, 5vw, 4rem), -0.03em, line-height 1.
- **Headline** (600, clamp(1.9rem, 3.6vw, 3rem), 1.16, -0.025em): section heads, max 760px; clamp(2rem, 3.2vw, 2.6rem) inside two-column splits.
- **Demo** (500, clamp(1.7rem, 4.4vw, 3.6rem), 1.22, -0.025em): the live text field; the comparison rows use 500 at clamp(1.5rem, 3.2vw, 2.5rem).
- **Title** (600, 19px, 1.3, -0.012em): feature names and privacy fact heads; 20px for install step heads.
- **Body** (400, 17px, 1.6; 16px under 640px): running text, 60–66ch. Section intros and the hero lede at line-height 1.65 (18px for section intros; clamp(1.06rem, 1.5vw, 1.2rem) for the hero lede).
- **Label** (600, 14px, sentence case, no tracking, ink-3): small headings over tables and the comparison column. Table column heads are 500 at 13px.
- **Key** (JetBrains Mono 500, 18px): keycaps; inline `code` and `kbd` at 0.86em; commands at 15px (13.5px on small screens).

### Named Rules
**The Native Marks Rule.** Every typeface must carry Vietnamese stacked diacritics as drawn glyphs; check ệ, ặ, ỗ, ữ at display weight before adopting any face.

**The Literal Mono Rule.** Mono is for what the user would literally type or read in a terminal. Never set headings, labels or UI chrome in mono.

## Layout

A single 1180px column with fluid gutters (clamp(20px, 4vw, 40px)), left-aligned. Sections are spaced by clamp(80px, 9vw, 120px); content under a section head starts 56px below it. Two-column splits use equal columns with a clamp(40px, 6vw, 96px) gap; features are a definition list (a large lead row, then full-width rows of name | one line | proof), privacy facts run two columns, install steps three. The hero's demo stage spans the full column.

At 960px the nav links drop, splits stack, feature rows stack their line above their proof, and steps go to one column. At 640px everything is one column, the install row stacks with the button and command bar at full width, and keycaps shrink to 40px.

## Elevation & Depth

Flat by default. Depth is a product cue, not a layout tool: only the things that represent physical or on-screen objects are lifted, with soft diffused shadows.

### Shadow Vocabulary
- **Window** (`0 2px 6px oklch(23% 0.014 260 / 0.04), 0 18px 44px -14px oklch(23% 0.014 260 / 0.10), 0 38px 76px -28px oklch(23% 0.014 260 / 0.10)`): the demo window only.
- **Key** (`0 1px 0 var(--line-2), 0 3px 8px -3px oklch(23% 0.014 260 / 0.08)`): keycaps at rest. When pressed the key drops 2px and the shadow collapses.
- **Accent lift** (`0 1px 0 oklch(100% 0 0 / 0.18) inset, 0 8px 20px -8px oklch(57% 0.185 32 / 0.42)`): the primary button; on hover it rises 2px and the shadow softens wider (`0 12px 26px -10px oklch(57% 0.185 32 / 0.5)`).

### Named Rules
**The Objects Lift Rule.** Only the window, keycaps and the primary button cast shadows. Content groups never do; they hang from hairlines.

## Shapes

Soft, welcoming corners: 8px for small chips of UI, 14px for the command bar and button (10px for the copy button inside it), 22px for the demo window, 12px for keycaps, 7px for inline `kbd`, 10px for step counters, and full pills for the language toggle, version badge and tags. Keys of every size get a 2px bottom border (or bottom shadow) so they read as pressable. Rules are 1px; the closing call to action uses a 1px firm hairline (`line-2`) to close the page gently.

## Components

### Buttons
Soft, warm and singular.
- **Shape:** 14px corners, 52px tall.
- **Primary:** vermilion fill, vermilion-paper text, 600 at 16px, 22px side padding, a download glyph drawn as inline SVG (`Download for Mac` / `Tải cho Mac`).
- **Hover / Focus:** darkens gently and rises 2px over 280ms on `--ease-flow`; `:active` settles cleanly (`scale(0.985)`); focus is the global 2px vermilion outline at 3px offset.
- There is one primary button per call-to-action row, leading before the command bar.

### Command Bar (signature)
The install line as a soft dark terminal: night fill, 14px corners, a dim `$` prompt, the command in mono, and a copy button on night-2 with 10px corners and a night-line border. On copy the button turns vermilion and depresses subtly on `:active`. Long commands scroll horizontally and fade at the right edge rather than wrap.

### Keycaps and kbd (signature)
Keycaps are 48px squares (108px for space) on the lit surface with a firm hairline, 12px corners and the Key shadow. A pressed key flashes vermilion and drops 2px for 140ms, then returns smoothly over 420ms on `--ease-flow`; keys from finished words fade to third ink. Inline `kbd` uses the same idea at text size: surface fill, firm hairline, 2px bottom border, 7px corners; on night it switches to night-2. Install step numbers are drawn as 10px-cornered keycaps too.

### Demo Window (signature)
A macOS-style window: 22px corners, hairline border, Window shadow, a 44px paper title bar with three soft 10px grey dots and a centred title. The field below is clickable and typable; its caret is a 3px vermilion bar breathing gently (`1.4s ease-in-out infinite`), held solid while typing. Words restored to English or expanded from an abbreviation settle from vermilion to ink over 720ms on `--ease-flow`.

### Chips (tags)
Pill, lit surface, firm hairline, 500 at 13px in second ink, with an optional bold 11px suffix in ink (app name plus EN or VI). A quiet 12px version pill (`v0.3.0`) sits beside the brand in `.nav` linking to Releases.

### Navigation
Sticky 64px bar on 84% paper with 18px blur; its bottom hairline appears only once the page scrolls. RK mark plus wordmark at 600 and the `v0.3.0` version pill, section links at 15px in second ink (ink on hover), a pill VI/EN toggle with ink fill for the active language, and a round GitHub button.

### Tables, Lists & Motion
Data tables are borderless except for hairlines between rows and a firm hairline under the head row, with tabular numerals. Fact and step lists are open grids where each item hangs from a firm top hairline with 26px of space above its title. Features are rows, not cells: each row carries its own proof (keycaps or chips) on the right, separated by hairlines.

Hero elements stagger in softly on `--ease-flow` (`heroIn` / `stageIn`) while below-the-fold sections and rows flow in via `IntersectionObserver` (`data-reveal`, `data-reveal="row"`, and `data-reveal="clip"` on the Rustkey comparison row). Switching VI/EN settles `<main>` over 280ms. Under `prefers-reduced-motion`, spatial movement and blinking stop while keeping content visible and state feedback clear.

## Do's and Don'ts

### Do:
- **Do** let the typing carry the proof: a keystroke sequence and its finished word (`vieejt` → việt), in a field or a table, before any claim.
- **Do** keep vermilion to caret, pressed key, primary action, confirmation and focus (The One Signal Rule).
- **Do** structure with 1px hairlines on paper and hang list items from a top rule.
- **Do** draw keys in CSS with a thicker bottom edge, and set them in JetBrains Mono.
- **Do** write every string in both Vietnamese and English and check the layout at both lengths.
- **Do** stop autoplay, scroll reveals and caret breathing under prefers-reduced-motion and show the finished state instead.

### Don't:
- **Don't** use screenshots or an icon-and-feature-card grid in place of the live demo.
- **Don't** put content in shadowed cards; only the window, keycaps and primary button lift (The Objects Lift Rule).
- **Don't** use decorative gradients; linear-gradient appears only as a mask to fade overflowing keys and commands.
- **Don't** add a second accent colour or tint sections with vermilion.
- **Don't** set headings or UI chrome in mono, or use a typeface without native Vietnamese stacked marks.
