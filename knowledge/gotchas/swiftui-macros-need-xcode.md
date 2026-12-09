---
type: gotcha
title: SwiftUI's @State needs Xcode's toolchain
description: With the Command Line Tools selected, swiftc can't find the SwiftUIMacros plugin, so any file using @State fails to build
---

# SwiftUI's @State needs Xcode's toolchain

- `@State` (and other SwiftUI property wrappers that are macros) expands through the `SwiftUIMacros` compiler plugin. The Command Line Tools don't ship that plugin; Xcode.app does. With `xcode-select -p` at `/Library/Developer/CommandLineTools`, `swiftc` fails with "plugin for module 'SwiftUIMacros' not found", and every Settings build or test that compiles `SettingsView.swift` fails with it.
- Fix on a machine with Xcode installed: `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`, or prefix the run with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` (`verify.py`, `scripts/test-shell.sh`, `make app`, `make release`).
- A Settings test that fails only on one Mac is worth checking against this before you chase the code.
