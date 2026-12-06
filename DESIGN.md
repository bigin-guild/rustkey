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

<!-- impeccable:design-map -->
Name: Rustkey
Colors: primary: accent oklch(57% 0.185 32); neutral: paper oklch(98.4% 0.004 250); primary: accent-hover oklch(53% 0.19 32); primary: accent-ink oklch(99.5% 0.006 33) (+12 more in the sidecar)
Fonts: Be Vietnam Pro (display, headline, demo, title, body, label); JetBrains Mono (key)
Spacing: gutter clamp(20px, 4vw, 40px), section clamp(80px, 9vw, 120px), block 56px, wrap 1180px
Radius: kbd 7px, s 8px, key 12px, m 14px, l 22px, pill 999px
North Star: "The Typing Proof"
Rules:
- The One Signal Rule. Vermilion marks input and action only: caret, pressed key, primary button, confirmation, focus.
- The Night Is a Terminal Rule. Night surfaces hold commands and the one data band that shows keys becoming words.
- The Native Marks Rule. Every typeface must carry Vietnamese stacked diacritics as drawn glyphs; check ệ, ặ, ỗ, ữ at display weight before adopting any face.
- The Literal Mono Rule. Mono is for what the user would literally type or read in a terminal.
- The Objects Lift Rule. Only the window, keycaps and the primary button cast shadows.
Elevation:
- Window: 0 2px 6px oklch(23% 0.014 260 / 0.04), 0 18px 44px -14px oklch(23% 0.014 260 / 0.10), 0 38px 76px -28px oklch(23% 0.014 260 / 0.10)
- Key: 0 1px 0 var(--line-2), 0 3px 8px -3px oklch(23% 0.014 260 / 0.08)
- Accent lift: 0 1px 0 oklch(100% 0 0 / 0.18) inset, 0 8px 20px -8px oklch(57% 0.185 32 / 0.42)
Don't:
- Don't use screenshots or an icon-and-feature-card grid in place of the live demo.
- Don't put content in shadowed cards; only the window, keycaps and primary button lift (The Objects Lift Rule).
- Don't use decorative gradients; linear-gradient appears only as a mask to fade overflowing keys and commands.
- Don't add a second accent colour or tint sections with vermilion.
- Don't set headings or UI chrome in mono, or use a typeface without native Vietnamese stacked marks.
Do:
- Do let the typing carry the proof: a keystroke sequence and its finished word (`vieejt` → việt), in a field or a table, before any claim.
- Do keep vermilion to caret, pressed key, primary action, confirmation and focus (The One Signal Rule).
- Do structure with 1px hairlines on paper and hang list items from a top rule.
- (+3 more)
Map: site/
Map: docs/sdlc/design-system.md
Full: .impeccable/design-full.md (read a section when you need its detail)
