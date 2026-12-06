#!/bin/sh
# AC-005, AC-006, AC-010: RKBench's settle, statistics and preflight logic,
# compiled without AppKit and run like scripts/test-shell.sh runs the shell's.
set -eu
cd "$(dirname "$0")/../.."

tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-harness-test.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

swiftc -O bench/harness/Settle.swift bench/harness/SettleTests.swift -o "$tmp/settle"
"$tmp/settle"

swiftc -O bench/harness/Preflight.swift bench/harness/PreflightTests.swift -o "$tmp/preflight"
"$tmp/preflight"
