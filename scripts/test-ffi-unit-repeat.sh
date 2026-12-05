#!/bin/sh
# The FFI unit tests share process-wide engine state; a race between them
# fails about one run in ten, so one green run proves nothing.
set -eu
cd "$(dirname "$0")/../rust/ffi"

binary="$(cargo test --lib --no-run 2>&1 | sed -n 's/.*Executable unittests src\/lib.rs (\(.*\))$/\1/p')"
[ -x "$binary" ] || {
    echo "could not find the FFI unit-test binary"
    exit 1
}
runs=200
failed=0
i=0
while [ "$i" -lt "$runs" ]; do
    "$binary" -q > /dev/null 2>&1 || failed=$((failed + 1))
    i=$((i + 1))
done
[ "$failed" -eq 0 ] || {
    echo "FFI unit tests failed $failed of $runs runs"
    exit 1
}
echo "FFI unit tests: $runs runs, all pass"
