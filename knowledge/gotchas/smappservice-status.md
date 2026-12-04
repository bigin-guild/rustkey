---
type: gotcha
title: SMAppService's status after the user switches a login item off
description: requiresApproval also means "switched off in Login Items"; only enabled means it opens at login
---

# SMAppService's status after the user switches a login item off

`SMAppService.mainApp.status` has no "switched off by the user" value. When the user turns an app off in System Settings → General → Login Items, macOS 13+ reports `.requiresApproval`, the same value as a fresh registration waiting for approval. So:

- Show a login item as on only for `.enabled`. Treat `.requiresApproval` as off, with a way into Login Items settings (`SMAppService.openSystemSettingsLoginItems()`).
- Never re-register by yourself after the first attempt: the user's switch-off looks like "not approved yet", and re-registering would fight it.
- `register()` can be refused while the status still reads `.requiresApproval`, so a footer must name the request that failed (add or remove), not guess it from the status.
- Register only from `/Applications` or `~/Applications`: a copy on the DMG, in a build folder or translocated from Downloads leaves a login item pointing at a path that goes away.

Rustkey keeps the system calls behind `LoginItem` closures (`macos/Sources/System/AppState.swift`) so tests never register their own binary.
