---
type: gotcha
title: A menu-bar app's memory floor, and what a shown window leaves behind
description: A bare AppKit status-item app is 11 MB; SwiftUI windows cost ~20 MB and keep most of it after closing
---

# A menu-bar app's memory floor

Measured with `footprint <pid>` (physical footprint) on Apple Silicon, macOS 27.2.1, 2026-12-04:

- An accessory `NSApplication` with one `NSStatusItem` and nothing else is **11 MB**. No budget below that is reachable.
- Building one `NSTabViewController` of four `NSHostingController` panes adds about **13 MB**, even if the window is never shown. Building Settings at launch made Rustkey 31 MB idle; building it on open made it 13–14 MB.
- Once a window has been shown, AppKit and SwiftUI keep their caches in the process. Releasing the window frees its objects (`heap <pid>` lists none) but gives back only about 2 MB, and `malloc_zone_pressure_relief` returns nothing. Only a separate process gets that memory back.

How to measure: `footprint <pid>` for the total, `heap <pid>` for live objects by class, `vmmap -summary <pid>` for dirty malloc against live bytes. Measure the signed app with Accessibility on (`make app`, relaunch), because an unsigned build without the grant can't start its tap. Open Settings through the real menu with `osascript` and System Events (`menu bar 1` of process "Rustkey").
