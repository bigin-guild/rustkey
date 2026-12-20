---
type: index
title: Knowledge map
description: Entry point. Read this, then open only the docs relevant to the task.
---

# Knowledge map

One line per doc: path — what it answers (≤12 words). Keep this file under ~80 lines; split into `<folder>/index.md` files when it grows.

## Conventions
-

## Decisions
- [decisions/scaling-roadmap.md](decisions/scaling-roadmap.md) — growth steps and their triggers; a met trigger sizes a change L
- [decisions/input-method-for-chromium.md](decisions/input-method-for-chromium.md) — why browsers type through an input method beside the tap

## Gotchas
- [gotchas/telex-tone-placement.md](gotchas/telex-tone-placement.md) — tone placement rules and why a leading tone key is a letter
- [gotchas/testing-the-event-tap.md](gotchas/testing-the-event-tap.md) — synthetic input bypasses the tap; verify with a real key press
- [gotchas/key-positions-are-chars.md](gotchas/key-positions-are-chars.md) — buffer positions are char indices; byte offsets panic
- [gotchas/english-list-collisions.md](gotchas/english-list-collisions.md) — why the English list drops entries that render a Vietnamese word
- [gotchas/telex-undo-vs-double-letters.md](gotchas/telex-undo-vs-double-letters.md) — undo keys equal double letters; measure restore rules on word lists
- [gotchas/published-willset.md](gotchas/published-willset.md) — a Combine sink on @Published still sees the old value
- [gotchas/frontmost-app-tracking.md](gotchas/frontmost-app-tracking.md) — ignore the app's own bundle ID; consume shortcut autorepeats
- [gotchas/globe-key-in-the-tap.md](gotchas/globe-key-in-the-tap.md) — fn chords skip keyDown; tap system-defined and mouse events too
- [gotchas/acceptance-run-fresh-checkout.md](gotchas/acceptance-run-fresh-checkout.md) — observe runs Run commands in a new worktree; mkdir output folders
- [gotchas/script-tests-and-red-at.md](gotchas/script-tests-and-red-at.md) — red-at copies tests without the exec bit; run them with sh
- [gotchas/menu-bar-app-memory.md](gotchas/menu-bar-app-memory.md) — 11 MB floor; a built or shown SwiftUI window keeps ~20 MB
- [gotchas/smappservice-status.md](gotchas/smappservice-status.md) — requiresApproval also means switched off; only enabled shows on
- [gotchas/urlsession-implicit-headers.md](gotchas/urlsession-implicit-headers.md) — URLSession sends Accept-Language; test privacy on the wire
- [gotchas/swift-text-across-the-ffi.md](gotchas/swift-text-across-the-ffi.md) — CRLF is one Swift Character; C strings stop at NUL
- [gotchas/input-method-bundle-id.md](gotchas/input-method-bundle-id.md) — ID needs text after .inputmethod.; enabling in code doesn't take
- [gotchas/swiftui-macros-need-xcode.md](gotchas/swiftui-macros-need-xcode.md) — @State needs Xcode's toolchain; the Command Line Tools lack the SwiftUIMacros plugin
- [gotchas/sudo-from-claude-code.md](gotchas/sudo-from-claude-code.md) — sudo can't read a password from Claude Code; use osascript's admin dialog
- [gotchas/foundation-private-var-paths.md](gotchas/foundation-private-var-paths.md) — resolvingSymlinksInPath drops /private; use realpath against kernel paths
- [gotchas/secure-input-holder.md](gotchas/secure-input-holder.md) — holder PID is the responsible app; the key is absent when nobody holds it
- [gotchas/input-method-word-ends.md](gotchas/input-method-word-ends.md) — the input method never sees clicks; words end by caret continuity
- [gotchas/open-save-panels.md](gotchas/open-save-panels.md) — panels run in their own process; their elements report the app's pid
- [gotchas/replacement-latency.md](gotchas/replacement-latency.md) — latency tail is one event per changed letter; one event with backspaces fails
- [gotchas/webkit-backspace-order.md](gotchas/webkit-backspace-order.md) — WebKit takes text before the Backspace ahead of it; how to probe

## Runbooks
- [runbooks/release.md](runbooks/release.md) — make release, then push the cask to the Homebrew tap
- [runbooks/site-deploy.md](runbooks/site-deploy.md) — website on Cloudflare Pages at rustkey.bigin.vn: build, DNS in Microsoft 365, keep AI crawlers allowed
- [runbooks/bench-on-intel.md](runbooks/bench-on-intel.md) — running the app benchmarks (EVKey included) on an Intel Mac

## Features
-
