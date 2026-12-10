---
type: gotcha
title: Open and save panels run in their own process
description: Text posted to the app never reaches its panel; the panel's elements report the app's pid
---

# Open and save panels run in their own process

Symptom: in a folder chooser's New Folder field (Antigravity's, TextEdit's Cmd+O), every key that adds a tone mark beeps and the letters stay as typed.

Cause: the panel runs in `com.apple.appkit.xpc.openAndSavePanelService` and draws in the app's window. Everything outside it names the app: the system-wide Accessibility lookup (the app from Rustkey's tap; `cannotComplete` for TextEdit's panel and from a command-line tool), the window list, and the panel's own elements, whose `AXUIElementGetPid` is the app's pid. Keys posted to the app's pid never reach the panel; the app beeps.

Fix: `OpenPanels` (in `KeyProcessor.swift`) observes each panel process and asks it for its focused element; the process the observer was made for is the panel, never the element's pid. A replacement reads what the notifications said and asks the panel once more, keeping it on `cannotComplete`: an open panel fails about 1 lookup in 150 while typed in.

How to detect: open a panel, focus its New Folder or search field, type `vieejt`; it must show `việt` with no beep. Repeat right after using Spotlight over the same app.
