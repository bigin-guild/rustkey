---
type: gotcha
title: Running a sudo command from Claude Code
description: Neither the Bash tool nor the ! prefix can read a sudo password; macOS's admin dialog can
---

# Running a sudo command from Claude Code

- **Symptom:** `sudo <cmd>` from the Bash tool fails with "sudo: a password is required". Typing `! sudo <cmd>` in the prompt fails too: "a terminal is required to read the password".
- **Cause:** neither path has a terminal for `sudo` to read the password from.
- **Fix:** have macOS ask for the administrator password in its own dialog:

  ```sh
  osascript -e 'do shell script "<cmd>" with administrator privileges'
  ```

  The dialog appears on the Mac's screen, and the user types the password there. The command runs as root and the call returns when it finishes. Quote `<cmd>` for AppleScript: escape any `"` inside it.
- **Use it only for a command the user asked for.** It changes the system, so name the command before running it.
- **Verify:** check the command's effect afterwards (for `xcode-select -s`, run `xcode-select -p`).
- Used first for [swiftui-macros-need-xcode.md](swiftui-macros-need-xcode.md).
