#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-signing-tests.XXXXXX")"
saved_app=""
built_app="0"

cleanup() {
  if [ -n "$saved_app" ] && [ -e "$saved_app" ]; then
    rm -rf Rustkey.app
    mv "$saved_app" Rustkey.app || true
  elif [ "$built_app" = "1" ]; then
    rm -rf Rustkey.app
  fi
  rm -rf "$tmp"
}
trap cleanup EXIT

fakes="$tmp/bin"
mkdir -p "$fakes"
log="$tmp/log"
: > "$log"

fakes_env() {
  env -u RUSTKEY_SIGN_IDENTITY -u RUSTKEY_NOTARY_PROFILE "$@"
}

cat > "$fakes/security" <<'SCRIPT'
#!/bin/sh
if [ "$1" = "find-identity" ]; then
  cat "$RUSTKEY_TEST_IDENTITIES"
fi
SCRIPT
chmod +x "$fakes/security"

cat > "$fakes/codesign" <<'SCRIPT'
#!/bin/sh
if [ "$1" = "-dv" ] || [ "$1" = "-d" ]; then
  cat "$RUSTKEY_TEST_CODESIGN_INFO"
else
  printf '%s\n' "$*" >> "$RUSTKEY_TEST_LOG"
fi
SCRIPT
chmod +x "$fakes/codesign"

cat > "$fakes/xcrun" <<'SCRIPT'
#!/bin/sh
printf '%s\n' "$*" >> "$RUSTKEY_TEST_LOG"
if [ "$1" = "notarytool" ] && [ "${RUSTKEY_TEST_FAIL_SUBMIT:-}" = "1" ]; then
  exit 1
fi
SCRIPT
chmod +x "$fakes/xcrun"

# Packaging builds the DMG with hdiutil and lays out its window with Finder:
# fake both so a test run neither mounts a disk image nor drives Finder.
export RUSTKEY_TEST_TMP="$tmp"
cat > "$fakes/hdiutil" <<'SCRIPT'
#!/bin/sh
for last; do :; done
case "$1" in
  create|convert) : > "$last" ;;
  attach)
    mnt="$RUSTKEY_TEST_TMP/Volumes/Rustkey"
    mkdir -p "$mnt"
    : > "$mnt/.DS_Store"
    printf '/dev/disk99\tApple_HFS\t%s\n' "$mnt"
    ;;
esac
SCRIPT
printf '#!/bin/sh\nexit 0\n' > "$fakes/osascript"
printf '#!/bin/sh\nexit 0\n' > "$fakes/SetFile"
chmod +x "$fakes/hdiutil" "$fakes/osascript" "$fakes/SetFile"

failures=0
fail() {
  printf 'FAIL %s\n' "$1"
  failures=$((failures + 1))
}

app="$tmp/Rustkey.app"
mkdir -p "$app/Contents/MacOS"

cat > "$tmp/devid" <<'EOF'
  1) 1234567890ABCDEF1234567890ABCDEF12345678 "Developer ID Application: Tam Mai (TEAMID)"
  2) ABCDEF1234567890ABCDEF1234567890ABCDEF12 "Apple Development: Tam Mai (TEAMID)"
     2 valid identities found
EOF

cat > "$tmp/appledev" <<'EOF'
  1) ABCDEF1234567890ABCDEF1234567890ABCDEF12 "Apple Development: Tam Mai (TEAMID)"
     1 valid identities found
EOF

cat > "$tmp/appledev-first" <<'EOF'
  1) ABCDEF1234567890ABCDEF1234567890ABCDEF12 "Apple Development: Tam Mai (TEAMID)"
  2) 1234567890ABCDEF1234567890ABCDEF12345678 "Developer ID Application: Tam Mai (TEAMID)"
     2 valid identities found
EOF

: > "$tmp/none"

cat > "$tmp/revoked" <<'EOF'
  1) B852FDD4219E4E24F03905778DE4704B490F0DBC "Apple Development: Tam Mai (OLDID)" (CSSMERR_TP_CERT_REVOKED)
  2) 1877F728C9C155D0E51F98C19D7F8077F4290124 "Apple Development: Tam Mai (OLDID)" (CSSMERR_TP_CERT_REVOKED)
  3) 3A2536DE5899908456E02EC6E3A4E18D7E992BE3 "Apple Development: Tam Mai (NEWID)"
     3 valid identities found
EOF

cat > "$tmp/only-revoked" <<'EOF'
  1) B852FDD4219E4E24F03905778DE4704B490F0DBC "Apple Development: Tam Mai (OLDID)" (CSSMERR_TP_CERT_REVOKED)
     1 valid identities found
EOF

# AC-001: Developer ID carries the hardened runtime and a secure timestamp.
: > "$log"
if ! fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/devid" RUSTKEY_TEST_LOG="$log" \
  ./scripts/sign.sh "$app" >/dev/null 2>&1; then
  fail "Developer ID: sign.sh exited non-zero"
fi
grep -Fq -- '--force --options runtime --timestamp --sign 1234567890ABCDEF1234567890ABCDEF12345678' "$log" \
  || fail "Developer ID: codesign did not receive the hardened runtime and timestamp"

# AC-001: Developer ID wins when Apple Development is listed first.
: > "$log"
if ! fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/appledev-first" RUSTKEY_TEST_LOG="$log" \
  ./scripts/sign.sh "$app" >/dev/null 2>&1; then
  fail "precedence: sign.sh exited non-zero"
fi
grep -Fq -- '--sign 1234567890ABCDEF1234567890ABCDEF12345678' "$log" \
  || fail "precedence: the Developer ID identity was not preferred"

# AC-001: an explicit identity wins over detection.
: > "$log"
if ! fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/devid" RUSTKEY_TEST_LOG="$log" \
  RUSTKEY_SIGN_IDENTITY="Apple Development: Other Person (OTHERID)" \
  ./scripts/sign.sh "$app" >/dev/null 2>&1; then
  fail "explicit identity: sign.sh exited non-zero"
fi
grep -Fq -- '--sign Apple Development: Other Person (OTHERID)' "$log" \
  || fail "explicit identity: codesign did not receive the override"
if grep -Fq "Tam Mai" "$log"; then
  fail "explicit identity: a detected identity was used instead"
fi

# AC-001: a SHA-1 override is resolved to its Developer ID name and flags.
: > "$log"
if ! fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/devid" RUSTKEY_TEST_LOG="$log" \
  RUSTKEY_SIGN_IDENTITY="1234567890ABCDEF1234567890ABCDEF12345678" \
  ./scripts/sign.sh "$app" >/dev/null 2>&1; then
  fail "SHA-1 override: sign.sh exited non-zero"
fi
grep -Fq -- '--force --options runtime --timestamp --sign 1234567890ABCDEF1234567890ABCDEF12345678' "$log" \
  || fail "SHA-1 override: the identity did not get its Developer ID flags"

# AC-002: Apple Development signs plainly.
: > "$log"
if ! fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/appledev" RUSTKEY_TEST_LOG="$log" \
  ./scripts/sign.sh "$app" >/dev/null 2>&1; then
  fail "Apple Development: sign.sh exited non-zero"
fi
grep -Fq -- '--force --sign ABCDEF1234567890ABCDEF1234567890ABCDEF12' "$log" \
  || fail "Apple Development: codesign did not receive the identity"
if grep -Fq -- '--options runtime' "$log" || grep -Fq -- '--timestamp' "$log"; then
  fail "Apple Development: signed with hardening or a timestamp"
fi

# AC-003: no identity falls back to ad-hoc with a warning and exits 0.
: > "$log"
if ! out="$(fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/none" RUSTKEY_TEST_LOG="$log" \
  ./scripts/sign.sh "$app" 2>&1)"; then
  fail "no identity: sign.sh exited non-zero"
fi
printf '%s' "$out" | grep -Fq "warning:" || fail "no identity: no warning was printed"
grep -Fq -- '--force --sign -' "$log" || fail "no identity: codesign did not sign ad-hoc"

# revoked duplicates: revoked identities sharing a name are skipped, and the
# usable one is named by its SHA-1.
: > "$log"
if ! fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/revoked" RUSTKEY_TEST_LOG="$log" \
  ./scripts/sign.sh "$app" >/dev/null 2>&1; then
  fail "revoked duplicates: sign.sh exited non-zero"
fi
grep -Fxq -- "--force --sign 3A2536DE5899908456E02EC6E3A4E18D7E992BE3 $app" "$log" \
  || fail "revoked duplicates: codesign did not receive the valid identity's SHA-1"

# only revoked: a keychain with nothing usable signs ad-hoc.
: > "$log"
if ! out="$(fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/only-revoked" RUSTKEY_TEST_LOG="$log" \
  ./scripts/sign.sh "$app" 2>&1)"; then
  fail "only revoked: sign.sh exited non-zero"
fi
printf '%s' "$out" | grep -Fq "warning:" || fail "only revoked: no warning was printed"
grep -Fxq -- "--force --sign - $app" "$log" || fail "only revoked: codesign did not sign ad-hoc"

# AC-004: a disk image is signed with a Developer ID and never ad-hoc.
: > "$log"
if ! fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/devid" RUSTKEY_TEST_LOG="$log" \
  ./scripts/sign.sh "$tmp/distribution.dmg" dmg >/dev/null 2>&1; then
  fail "dmg signing: sign.sh exited non-zero"
fi
grep -Fq -- '--force --timestamp --sign 1234567890ABCDEF1234567890ABCDEF12345678' "$log" \
  || fail "dmg signing: the disk image was not signed with a timestamp"
if grep -Fq -- '--options runtime' "$log"; then
  fail "dmg signing: hardened runtime was applied to a disk image"
fi

: > "$log"
if fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/none" RUSTKEY_TEST_LOG="$log" \
  ./scripts/sign.sh "$tmp/ad-hoc.dmg" dmg >"$tmp/dmg.out" 2>&1; then
  fail "dmg signing: an ad-hoc disk image was accepted"
fi
grep -Fq "Developer ID Application" "$tmp/dmg.out" \
  || fail "dmg signing: the error does not name the certificate"
[ ! -s "$log" ] || fail "dmg signing: codesign ran without an identity"

if [ -e Rustkey.app ]; then
  mv Rustkey.app "$tmp/saved-Rustkey.app"
  saved_app="$tmp/saved-Rustkey.app"
fi
built_app="1"

# AC-004: packaging refuses an ad-hoc app and leaves no DMG.
out_dmg="$tmp/not-created.dmg"
if RUSTKEY_SIGN_IDENTITY=- ./scripts/package.sh "$out_dmg" >"$tmp/package.out" 2>&1; then
  fail "package: a non-Developer-ID app was packaged"
fi
grep -Fq "Developer ID Application" "$tmp/package.out" \
  || fail "package: the error does not name the certificate"
[ ! -f "$out_dmg" ] || fail "package: a DMG was created"

# AC-004: packaging refuses a Developer ID app without the hardened runtime.
printf 'Authority=Developer ID Application: Tam Mai (TEAMID)\n' > "$tmp/info-no-runtime"
: > "$log"
if fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/devid" RUSTKEY_TEST_LOG="$log" \
  RUSTKEY_TEST_CODESIGN_INFO="$tmp/info-no-runtime" \
  ./scripts/package.sh "$tmp/no-runtime.dmg" >"$tmp/package-runtime.out" 2>&1; then
  fail "package: an app without the hardened runtime was packaged"
fi
grep -Fq "hardened runtime" "$tmp/package-runtime.out" \
  || fail "package: the error does not name the hardened runtime"
[ ! -f "$tmp/no-runtime.dmg" ] || fail "package: a DMG was created without the runtime"

# AC-004: a properly signed app packages into a signed DMG.
printf 'Authority=Developer ID Application: Tam Mai (TEAMID)\nRuntime Version=10.13.0\n' > "$tmp/info-good"
: > "$log"
if ! fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_IDENTITIES="$tmp/devid" RUSTKEY_TEST_LOG="$log" \
  RUSTKEY_TEST_CODESIGN_INFO="$tmp/info-good" \
  ./scripts/package.sh "$tmp/good.dmg" >"$tmp/package-good.out" 2>&1; then
  fail "package: a valid Developer ID app was refused"
fi
[ -f "$tmp/good.dmg" ] || fail "package: no DMG was created"
grep -Fq -- '--force --timestamp --sign 1234567890ABCDEF1234567890ABCDEF12345678' "$log" \
  || fail "package: the DMG was not signed with the Developer ID identity"

# AC-005: notarization submits with the profile, waits and staples.
dmg="$tmp/Rustkey.dmg"
: > "$dmg"
: > "$log"
if ! PATH="$fakes:$PATH" RUSTKEY_TEST_LOG="$log" RUSTKEY_NOTARY_PROFILE="test-profile" \
  ./scripts/notarize.sh "$dmg" >/dev/null 2>&1; then
  fail "notarize: exited non-zero"
fi
first="$(sed -n '1p' "$log")"
second="$(sed -n '2p' "$log")"
[ "$first" = "notarytool submit $dmg --keychain-profile test-profile --wait" ] \
  || fail "notarize: the submit command is wrong"
[ "$second" = "stapler staple $dmg" ] || fail "notarize: the ticket was not stapled after the submit"

# AC-005: the default profile is used only when no override is set.
: > "$log"
if ! fakes_env PATH="$fakes:$PATH" RUSTKEY_TEST_LOG="$log" ./scripts/notarize.sh "$dmg" >/dev/null 2>&1; then
  fail "notarize default profile: exited non-zero"
fi
grep -Fq "notarytool submit $dmg --keychain-profile rustkey-notary --wait" "$log" \
  || fail "notarize default profile: the default profile name is wrong"

# AC-005: a failed submit is not stapled.
: > "$log"
if PATH="$fakes:$PATH" RUSTKEY_TEST_LOG="$log" RUSTKEY_TEST_FAIL_SUBMIT=1 \
  ./scripts/notarize.sh "$dmg" >/dev/null 2>&1; then
  fail "notarize: a failed submit still succeeded"
fi
if grep -Fq "stapler staple" "$log"; then
  fail "notarize: the ticket was stapled after a failed submit"
fi

# AC-005: a missing DMG is a clear error.
if PATH="$fakes:$PATH" ./scripts/notarize.sh "$tmp/missing.dmg" >"$tmp/missing.out" 2>&1; then
  fail "notarize: a missing DMG was accepted"
fi
grep -Fq "not found" "$tmp/missing.out" || fail "notarize: no clear error for a missing DMG"

if [ "$failures" -gt 0 ]; then
  exit 1
fi
echo "signing tests: all cases pass"
