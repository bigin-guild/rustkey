---
type: gotcha
title: Script tests and verify.py red --at
description: red-at copies test files without the executable bit; invoke them with sh
---

`verify.py red --at <ref>` copies each AC's test file into a temporary worktree with
`shutil.copyfile`, which keeps the contents but not the file mode. A shell script
that is an AC's Run command must therefore be invoked as `sh ./scripts/<test>.sh`
in the change file; calling it directly fails in the copy with "Permission denied"
and the red is not recorded.
