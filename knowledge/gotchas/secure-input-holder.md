---
type: gotcha
title: Who holds Secure Input
description: kCGSSessionSecureInputPID names the responsible app, and is absent while nobody holds it
---

# Who holds Secure Input

`IsSecureEventInputEnabled()` is system-wide: it is true when any process holds Secure Input, and says nothing about which. The holder is in the IORegistry root's `IOConsoleUsers` array, as `kCGSSessionSecureInputPID` in the on-console session (`SecureInputOwner.currentPID()`).

- The key is **absent** while nobody holds Secure Input, so `ioreg -l -w 0 | grep kCGSSessionSecureInputPID` prints nothing on a healthy Mac. That isn't a broken lookup: test it while something holds Secure Input (`EnableSecureEventInput()` in a scratch program, or Terminal → Secure Keyboard Entry).
- The PID is the **responsible app**, not the process that called `EnableSecureEventInput()`: a command run in a terminal shows as the terminal app (Orca, iTerm2, Terminal). A test can't expect its own PID; `SecureInputOwnerTests` checks for a running, named process instead.
- Terminal's Secure Keyboard Entry (and apps like it) holds Secure Input only while focused: it lets go **as soon as Rustkey's menu opens**, so a read in `menuNeedsUpdate` sees it off. The menu shows what the last timer tick saw (`TypingBlockMonitor.secureNotice()`), and must not refresh on open.
- `loginwindow` can keep Secure Input after an unlock. It can't be quit, so the menu says to lock and unlock the Mac.
- Under Secure Input macOS greys out every third-party input method in the input menu, the Rustkey input source included, with or without input modes (Minkey's Telex mode too), while Apple's own sources (Vietnamese – Simple Telex, Pinyin) stay selectable. The Text Input Sources API still reports Rustkey's source as enabled and selectable, so check the menu, not `TISGetInputSourceProperty`. Letting the input method type under Secure Input therefore gains nothing, and the workaround while another app holds it is Apple's Vietnamese input source. Tested 2026-12-10 with a background process holding Secure Input.
- Whether the event tap still sees keys under Secure Input hasn't been measured; the tap's `secure` check passes them through either way.

Found in 2026-12-10-m-typing-blocked-mark.
