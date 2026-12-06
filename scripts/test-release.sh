#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-release-tests.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

fail() {
  echo "release tests: $1" >&2
  exit 1
}

# cask case: the cask names the version, the DMG's checksum and the release asset.
command -v ruby > /dev/null || fail "cask case: ruby is not installed, so the cask's syntax can't be checked"
printf 'not a real image' > "$tmp/Rustkey.dmg"
sum="$(shasum -a 256 "$tmp/Rustkey.dmg" | cut -d ' ' -f 1)"
sh ./scripts/cask.sh 1.2.3 "$tmp/Rustkey.dmg" > "$tmp/rustkey.rb" || fail "cask case: cask.sh failed"
cask="$(cat "$tmp/rustkey.rb")"
for line in \
  'cask "rustkey" do' \
  'version "1.2.3"' \
  "sha256 \"$sum\"" \
  'url "https://github.com/bigin-guild/rustkey/releases/download/v#{version}/Rustkey.dmg"' \
  'homepage "https://github.com/bigin-guild/rustkey"' \
  'depends_on macos: ">= :ventura"' \
  'app "Rustkey.app"' \
  'uninstall quit: "dev.rustkey.app"' \
  '"~/Library/Application Support/Rustkey",' \
  '"~/Library/Preferences/dev.rustkey.app.plist",'; do
  printf '%s\n' "$cask" | grep -Fq "$line" || fail "cask case: missing line: $line"
done
ruby -c "$tmp/rustkey.rb" > /dev/null || fail "cask case: the cask is not valid Ruby"
echo "cask case: ok"

# cask refusals: a missing DMG or a malformed version prints no cask.
if sh ./scripts/cask.sh 1.2.3 "$tmp/missing.dmg" > "$tmp/out" 2> "$tmp/err"; then
  fail "cask refusals: a missing DMG was accepted"
fi
grep -Fq "missing.dmg" "$tmp/err" || fail "cask refusals: the error does not name the DMG: $(cat "$tmp/err")"
[ ! -s "$tmp/out" ] || fail "cask refusals: a cask was printed for a missing DMG"
for bad in "v1.2" "1.2.3
x" "1.2.3 "; do
  if sh ./scripts/cask.sh "$bad" "$tmp/Rustkey.dmg" > "$tmp/out" 2> "$tmp/err"; then
    fail "cask refusals: the version '$bad' was accepted"
  fi
  grep -Fq "is not <major>.<minor>.<patch>" "$tmp/err" || fail "cask refusals: no version error for '$bad': $(cat "$tmp/err")"
  [ ! -s "$tmp/out" ] || fail "cask refusals: a cask was printed for the version '$bad'"
done
cp "$tmp/Rustkey.dmg" "$tmp/locked.dmg"
chmod 000 "$tmp/locked.dmg"
if sh ./scripts/cask.sh 1.2.3 "$tmp/locked.dmg" > "$tmp/out" 2> "$tmp/err"; then
  fail "cask refusals: an unreadable DMG gave a cask"
fi
[ ! -s "$tmp/out" ] || fail "cask refusals: a cask was printed for an unreadable DMG"
sh ./scripts/cask.sh --check-version 1.2.3 > "$tmp/out" 2> "$tmp/err" || fail "cask refusals: --check-version refused 1.2.3"
[ ! -s "$tmp/out" ] || fail "cask refusals: --check-version printed output"
if sh ./scripts/cask.sh --check-version 1.0 > "$tmp/out" 2> "$tmp/err"; then
  fail "cask refusals: --check-version accepted 1.0"
fi
grep -Fq "is not <major>.<minor>.<patch>" "$tmp/err" || fail "cask refusals: --check-version gave no version error: $(cat "$tmp/err")"
echo "cask refusals: ok"

# release refusals: each stops before any build, naming its cause.
fakes="$tmp/bin"
mkdir -p "$fakes"
cat > "$fakes/git" <<'SCRIPT'
#!/bin/sh
case "$1" in
  status)
    [ -n "${FAKE_STATUS_FAIL:-}" ] && { echo "fatal: not a git repository" >&2; exit 128; }
    [ -n "${FAKE_DIRTY:-}" ] && echo " M macos/Sources/App/main.swift"
    exit 0 ;;
  ls-remote)
    [ "$3" = "https://github.com/bigin-guild/rustkey" ] || { echo "ls-remote asked $3, not bigin-guild/rustkey" >&2; exit 2; }
    [ -n "${FAKE_LS_FAIL:-}" ] && { echo "fatal: unable to access" >&2; exit 128; }
    [ -n "${FAKE_TAG:-}" ] && printf '%s\t%s\n' 0123456789abcdef "$4"
    exit 0 ;;
esac
exec /usr/bin/git "$@"
SCRIPT
cat > "$fakes/gh" <<'SCRIPT'
#!/bin/sh
case " $* " in
  *" auth status --hostname github.com "*)
    [ -n "${FAKE_NO_AUTH:-}" ] && { echo "You are not logged into any GitHub hosts." >&2; exit 1; }
    exit 0 ;;
  *" auth status "*)
    echo "gh auth status without --hostname github.com" >&2
    exit 1 ;;
  *" api repos/bigin-guild/rustkey/commits/"*)
    [ -n "${FAKE_UNPUSHED:-}" ] && { echo "gh: No commit found for SHA (HTTP 422)" >&2; exit 1; }
    exit 0 ;;
  *" api "*)
    echo "gh api asked another repository: $*" >&2
    exit 1 ;;
esac
case " $* " in
  *" --repo bigin-guild/rustkey "*) ;;
  *) echo "gh called without --repo bigin-guild/rustkey: $*" >&2; exit 1 ;;
esac
case " $* " in
  *" release view "*)
    [ -n "${FAKE_RELEASED:-}" ] && exit 0
    [ -n "${FAKE_GH_ERROR:-}" ] && { echo "HTTP 503: Service Unavailable" >&2; exit 1; }
    echo "release not found" >&2
    exit 1 ;;
esac
echo "gh called unexpectedly: $*" >&2
exit 1
SCRIPT
cat > "$fakes/build-stub" <<'SCRIPT'
#!/bin/sh
echo "build started" >> "$BUILD_LOG"
exit 1
SCRIPT
cp "$fakes/build-stub" "$fakes/swiftc"
cp "$fakes/build-stub" "$fakes/cargo"
cp "$fakes/build-stub" "$fakes/xcrun"
chmod +x "$fakes/git" "$fakes/gh" "$fakes/swiftc" "$fakes/cargo" "$fakes/xcrun"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' macos/Info.plist)"
export BUILD_LOG="$tmp/build.log"

refuses() {
  name="$1"
  expected="$2"
  shift 2
  if env "$@" PATH="$fakes:$PATH" sh ./scripts/release.sh > "$tmp/out" 2> "$tmp/err"; then
    fail "release refusals: $name was released"
  fi
  grep -Fq "$expected" "$tmp/err" || fail "release refusals: $name: no '$expected' in: $(cat "$tmp/err")"
  [ ! -e "$BUILD_LOG" ] || fail "release refusals: $name started a build"
}
refuses "a dirty tree" "uncommitted" FAKE_DIRTY=1
refuses "a failing git status" "could not read the working tree" FAKE_STATUS_FAIL=1
refuses "an unpushed HEAD" "is not on bigin-guild/rustkey" FAKE_UNPUSHED=1
refuses "a logged-out gh" "gh auth login" FAKE_NO_AUTH=1
refuses "an existing release" "v$version already exists" FAKE_RELEASED=1
refuses "a failing release lookup" "HTTP 503" FAKE_GH_ERROR=1
refuses "an existing tag" "tag v$version already exists" FAKE_TAG=1
refuses "a failing tag lookup" "could not check for tag v$version" FAKE_LS_FAIL=1
echo "release refusals: ok"

echo "release tests: all cases pass"
