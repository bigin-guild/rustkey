---
type: gotcha
title: Foundation drops /private from resolved paths; the mount table doesn't
description: compare a path with statfs or the kernel through realpath(3), not resolvingSymlinksInPath
---

# Foundation drops /private from resolved paths; the mount table doesn't

`URL.resolvingSymlinksInPath()` turns `/private/var/folders/…` back into `/var/folders/…` (and `/private/tmp` into `/tmp`). The kernel reports the real path: `statfs`'s `f_mntonname` for an image mounted under `$TMPDIR` reads `/private/var/folders/…/mount`. Comparing the two never matches, so a "is this a mount point?" check silently answers no.

Resolve with `realpath(3)` when the other side comes from the kernel (`UpdateInstall.isMountPoint`). Check `isSymbolicLink` first if a link there must not be followed.

Related: the Security framework's `kSecCSNoNetworkAccess` isn't imported under that name in Swift; it is `SecCSFlags.noNetworkAccess`.
