---
name: Rustkey
description: The marketing site for Rustkey, a Vietnamese input method for macOS, where the typing itself is the proof.
colors:
  paper: "oklch(97.6% 0.004 255)"
  paper-2: "oklch(95% 0.005 255)"
  surface: "oklch(99.5% 0.002 255)"
  ink: "oklch(19% 0.012 262)"
  ink-2: "oklch(43% 0.014 262)"
  ink-3: "oklch(50% 0.012 262)"
  line: "oklch(89.5% 0.006 262)"
  line-2: "oklch(83% 0.008 262)"
  accent: "oklch(55.5% 0.2 33)"
  accent-hover: "oklch(51% 0.2 33)"
  accent-ink: "oklch(99% 0.01 33)"
  night: "oklch(20% 0.014 262)"
  night-2: "oklch(26% 0.016 262)"
  night-line: "oklch(34% 0.016 262)"
  night-ink: "oklch(96% 0.006 262)"
  night-ink-2: "oklch(76% 0.012 262)"
typography:
  display:
    fontFamily: "'Be Vietnam Pro', ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(2.6rem, 5.6vw, 5rem)"
    fontWeight: 800
    lineHeight: 1.04
    letterSpacing: "-0.038em"
  headline:
    fontFamily: "'Be Vietnam Pro', ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(2rem, 4vw, 3.3rem)"
    fontWeight: 800
    lineHeight: 1.1
    letterSpacing: "-0.032em"
  demo:
    fontFamily: "'Be Vietnam Pro', ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(1.7rem, 4.4vw, 3.6rem)"
    fontWeight: 500
    lineHeight: 1.22
    letterSpacing: "-0.025em"
  title:
    fontFamily: "'Be Vietnam Pro', ui-sans-serif, system-ui, sans-serif"
    fontSize: "19px"
    fontWeight: 700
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
  kbd: "5px"
  s: "6px"
  key: "9px"
  m: "10px"
  l: "16px"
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
    rounded: "7px"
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

The site is a precise tool page in the Linear / Raycast register, played straight: cool near-white paper, near-black ink, and one vermilion accent that only ever means "a key was just pressed" or "do this now". The centrepiece is a live text field inside a drawn macOS window, with CSS keycaps lighting under it as the keys land, so the product proves itself by typing rather than by screenshots or icons.

Structure comes from hairlines and type, not boxes. Sections are open bands on the paper separated by 1px rules; lists of facts, features and install steps hang from a top rule instead of sitting in cards. Display type is large, heavy and tightly tracked in Be Vietnam Pro, whose stacked Vietnamese marks (ệ, ặ, ỗ, ữ) are drawn natively. JetBrains Mono appears only where something is literally typed: keys, commands, file paths.

One dark band (night) carries the English-mixing table, and the install command always sits on night, so the terminal reads as a terminal. Everything else stays on paper.

**Key Characteristics:**
- One accent, rationed to the caret, the pressed key, the primary action and confirmation states.
- Hairline structure on open paper; the demo window is the only lifted surface.
- Heavy, negatively tracked Be Vietnam Pro display; mono only for literal input.
- Keycaps and inline `kbd` drawn in CSS with a thicker bottom edge.
- Bilingual by construction: every string exists in Vietnamese and English, and the layout must hold both lengths.

## Colors

A cool, nearly achromatic ground (hue 255–262, chroma at most 0.016) with a single warm vermilion (hue 33) doing all the signalling.

### Primary
- **Caret Vermilion** (accent): the blinking caret, the keycap at the moment it is pressed, the Download DMG button, the copy button once copied, the colour a restored or expanded word settles from, bold words in the demo note, the focus ring and text selection. **Pressed Vermilion** (accent-hover) is its hover state on the button only. **Vermilion Paper** (accent-ink) is the text on any accent fill.

### Neutral
- **Cool Paper** (paper): the page ground, the nav (at 86% with blur) and the demo window's title bar.
- **Shaded Paper** (paper-2): inline `code` fills and quiet hover fills (the GitHub nav button).
- **Lit Surface** (surface): the demo window body, keycaps, `kbd`, tags, the language toggle track: anything that should read as an object on the paper.
- **Ink** (ink): headings, primary text, active toggle fill, the closing rule above the final call to action.
- **Second Ink** (ink-2): body copy under headings, nav links, secondary table cells, idle keycap legends.
- **Third Ink** (ink-3): metadata lines, table column heads, small labels, the window title, spent keycaps.
- **Hairline** (line) and **Firm Hairline** (line-2): section and table rules, borders on window and tags; line-2 for the top rule of feature, fact and step lists and for keycap borders.
- **Night** (night, night-2, night-line, night-ink, night-ink-2): the command bar and the English-mixing band, with night-2 for buttons and `kbd` on night, night-line for rules on night, and the two night inks for text.

### Named Rules
**The One Signal Rule.** Vermilion marks input and action only: caret, pressed key, primary button, confirmation, focus. It is never a heading colour, a section fill, or decoration.

**The Night Is a Terminal Rule.** Night surfaces hold commands and the one data band that shows keys becoming words. Don't use night as a generic contrast section.

## Typography

**Display Font:** Be Vietnam Pro (with ui-sans-serif, system-ui), self-hosted, weights 400–800, Vietnamese subset.
**Body Font:** Be Vietnam Pro.
**Label/Mono Font:** JetBrains Mono (with ui-monospace, SF Mono, Menlo), weights 400 and 500.

**Character:** A Vietnamese-drawn grotesque used heavy and tight for statements, relaxed and regular for reading; mono stays out of the way until a key or command appears.

### Hierarchy
- **Display** (800, clamp(2.6rem, 5.6vw, 5rem), 1.04, -0.038em): the hero headline, max 19ch (17ch in English). The closing statement uses the same voice at clamp(2.2rem, 5vw, 4.2rem); the Telex & VNI feature lead at clamp(2.2rem, 5vw, 4rem), -0.04em, line-height 1.
- **Headline** (800, clamp(2rem, 4vw, 3.3rem), 1.1, -0.032em): section heads, max 760px; clamp(2rem, 3.2vw, 2.6rem) inside two-column splits.
- **Demo** (500, clamp(1.7rem, 4.4vw, 3.6rem), 1.22, -0.025em): the live text field; the comparison rows use 500 at clamp(1.5rem, 3.2vw, 2.5rem).
- **Title** (700, 19px, 1.3, -0.012em): feature names and privacy fact heads; 20px for install step heads.
- **Body** (400, 17px, 1.6; 16px under 640px): running text, 60–66ch. Section intros at 18px; the hero lede at clamp(1.06rem, 1.5vw, 1.2rem).
- **Label** (600, 14px, sentence case, no tracking, ink-3): small headings over tables and the comparison column. Table column heads are 500 at 13px.
- **Key** (JetBrains Mono 500, 18px): keycaps; inline `code` and `kbd` at 0.86em; commands at 15px (13.5px on small screens).

### Named Rules
**The Native Marks Rule.** Every typeface must carry Vietnamese stacked diacritics as drawn glyphs; check ệ, ặ, ỗ, ữ at display weight before adopting any face.

**The Literal Mono Rule.** Mono is for what the user would literally type or read in a terminal. Never set headings, labels or UI chrome in mono.

## Layout

A single 1180px column with fluid gutters (clamp(20px, 4vw, 40px)), left-aligned. Sections are spaced by clamp(80px, 9vw, 120px); content under a section head starts 56px below it. Two-column splits use equal columns with a clamp(40px, 6vw, 96px) gap; features are a definition list (a large lead row, then full-width rows of name | one line | proof), privacy facts run two columns, install steps three. The hero's demo stage spans the full column.

At 960px the nav links drop, splits stack, feature rows stack their line above their proof, and steps go to one column. At 640px everything is one column, the install row stacks with the command bar and button at full width, and keycaps shrink to 40px.

## Elevation & Depth

Flat by default. Depth is a product cue, not a layout tool: only the things that represent physical or on-screen objects are lifted.

### Shadow Vocabulary
- **Window** (`0 1px 2px oklch(19% 0.012 262 / 0.06), 0 12px 32px -8px oklch(19% 0.012 262 / 0.14), 0 40px 80px -24px oklch(19% 0.012 262 / 0.16)`): the demo window only.
- **Key** (`0 1px 0 var(--line-2), 0 2px 3px -1px oklch(19% 0.012 262 / 0.12)`): keycaps at rest. When pressed the key drops 2px and the shadow collapses.
- **Accent lift** (`0 1px 0 oklch(45% 0.18 33) inset, 0 6px 16px -6px oklch(55.5% 0.2 33 / 0.55)`): the primary button; on hover it rises 1px and the glow grows.

### Named Rules
**The Objects Lift Rule.** Only the window, keycaps and the primary button cast shadows. Content groups never do; they hang from hairlines.

## Shapes

Gentle, tool-like corners: 6px for small chips of UI, 10px for the command bar and button, 16px for the demo window, 9px for keycaps, 5px for inline `kbd`, and full pills for the language toggle and tags. Keys of every size get a 2px bottom border (or bottom shadow) so they read as pressable. Rules are 1px; the one exception is the 1px ink rule over the closing call to action, which closes the page.

## Components

### Buttons
Confident, warm and singular.
- **Shape:** 10px corners, 52px tall.
- **Primary:** vermilion fill, vermilion-paper text, 600 at 16px, 22px side padding, a download glyph drawn as inline SVG.
- **Hover / Focus:** darkens to pressed vermilion and rises 1px over 0.2s on the expo-out curve; focus is the global 2px vermilion outline at 3px offset.
- There is one primary button per call-to-action row, always paired with the command bar.

### Command Bar (signature)
The install line as a small terminal: night fill, a dim `$` prompt, the command in mono, and a copy button on night-2 with a night-line border. On copy the button turns vermilion. Long commands scroll horizontally and fade at the right edge rather than wrap. A smaller variant (46px) exists for inline use.

### Keycaps and kbd (signature)
Keycaps are 48px squares (108px for space) on the lit surface with a firm hairline, 9px corners and the Key shadow. A pressed key flashes vermilion and drops 2px for 140ms, then returns; keys from finished words fade to third ink. Inline `kbd` uses the same idea at text size: surface fill, firm hairline, 2px bottom border, 5px corners; on night it switches to night-2. Install step numbers are drawn as keycaps too.

### Demo Window (signature)
A macOS-style window: 16px corners, hairline border, Window shadow, a 44px paper title bar with three grey dots and a centred title. The field below is clickable and typable; its caret is a 3px vermilion bar blinking on 1.1s steps, held solid while typing. Words restored to English or expanded from an abbreviation settle from vermilion to ink over 0.5s.

### Chips (tags)
Pill, lit surface, firm hairline, 500 at 13px in second ink, with an optional bold 11px suffix in ink (app name plus EN or VI).

### Navigation
Sticky 64px bar on 86% paper with blur; its bottom hairline appears only once the page scrolls. RK mark plus wordmark at 700, section links at 15px in second ink (ink on hover), a pill VI/EN toggle with ink fill for the active language, and a round GitHub button.

### Tables and Lists
Data tables are borderless except for hairlines between rows and a firm hairline under the head row, with tabular numerals. Fact and step lists are open grids where each item hangs from a firm top hairline with 26px of space above its title. Features are rows, not cells: each row carries its own proof (keycaps or chips) on the right, separated by hairlines.

## Do's and Don'ts

### Do:
- **Do** let the typing carry the proof: a keystroke sequence and its finished word (`vieejt` → việt), in a field or a table, before any claim.
- **Do** keep vermilion to caret, pressed key, primary action, confirmation and focus (The One Signal Rule).
- **Do** structure with 1px hairlines on paper and hang list items from a top rule.
- **Do** draw keys in CSS with a thicker bottom edge, and set them in JetBrains Mono.
- **Do** write every string in both Vietnamese and English and check the layout at both lengths.
- **Do** stop autoplay and caret blinking under prefers-reduced-motion and show the finished state instead.

### Don't:
- **Don't** use screenshots or an icon-and-feature-card grid in place of the live demo.
- **Don't** put content in shadowed cards; only the window, keycaps and primary button lift (The Objects Lift Rule).
- **Don't** use decorative gradients; linear-gradient appears only as a mask to fade overflowing keys and commands.
- **Don't** add a second accent colour or tint sections with vermilion.
- **Don't** set headings or UI chrome in mono, or use a typeface without native Vietnamese stacked marks.
