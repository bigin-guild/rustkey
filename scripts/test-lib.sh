# Helpers for the tests of the build and release scripts. Sourced from the repository root.

# Makes the scratch folder $tmp; leaving the test removes it and puts back an app set aside.
test_tmp() {
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-$1.XXXXXX")"
  saved_app=""
  app_set_aside="0"
  trap cleanup EXIT
}

# Moves a built Rustkey.app out of the way of the builds the test runs.
set_aside_app() {
  if [ -e Rustkey.app ]; then
    mv Rustkey.app "$tmp/saved-Rustkey.app"
    saved_app="$tmp/saved-Rustkey.app"
  fi
  app_set_aside="1"
}

cleanup() {
  if [ "$app_set_aside" = "1" ]; then
    rm -rf Rustkey.app
    if [ -n "$saved_app" ] && [ -e "$saved_app" ]; then
      mv "$saved_app" Rustkey.app || true
    fi
  fi
  rm -rf "$tmp"
}

# Writes an executable stand-in for the tool $2 into the folder $1; its body comes on stdin.
fake_tool() {
  mkdir -p "$1"
  { echo '#!/bin/sh'; cat; } > "$1/$2"
  chmod +x "$1/$2"
}
