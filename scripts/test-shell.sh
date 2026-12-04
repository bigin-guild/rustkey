#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
out="$(mktemp "${TMPDIR:-/tmp}/rustkey-strategy-tests.XXXXXX")"
trap 'rm -f "$out"' EXIT
swiftc -O macos/Sources/Input/InjectionStrategy.swift macos/Tests/InjectionStrategyTests.swift -o "$out"
"$out"
