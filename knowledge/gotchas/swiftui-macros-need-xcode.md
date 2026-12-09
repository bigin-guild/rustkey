---
type: gotcha
title: SwiftUI's @State needs Xcode's toolchain
description: With the Command Line Tools selected, swiftc can't find the SwiftUIMacros plugin, so any file using @State fails to build
---

# SwiftUI's @State needs Xcode's toolchain

- **Symptom:** `swiftc` fails with "external macro implementation type 'SwiftUIMacros.StateMacro' could not be found … plugin for module 'SwiftUIMacros' not found". Every Settings build or test that compiles `SettingsView.swift` fails, and so do `make app` and `make release`. A Settings test that fails on one Mac only may be this.
- **Cause:** `@State` (and the other SwiftUI property wrappers that are macros) expands through the `SwiftUIMacros` compiler plugin. Xcode.app ships that plugin; the Command Line Tools don't. `xcode-select -p` shows which toolchain is active.
- **Fix, once per Mac:** `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`. From Claude Code, `sudo` can't ask for the password; use the dialog in [sudo-from-claude-code.md](sudo-from-claude-code.md). For one run without switching, prefix the command with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.
- **Detect:** `xcode-select -p` should print `/Applications/Xcode.app/Contents/Developer`. The Mac mini, which signs releases, was switched on 2026-12-09.
