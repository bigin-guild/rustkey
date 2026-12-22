#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./scripts/swift-sources.sh

strategy="$(mktemp "${TMPDIR:-/tmp}/rustkey-strategy-tests.XXXXXX")"
injector="$(mktemp "${TMPDIR:-/tmp}/rustkey-injector-tests.XXXXXX")"
route="$(mktemp "${TMPDIR:-/tmp}/rustkey-route-tests.XXXXXX")"
menu="$(mktemp "${TMPDIR:-/tmp}/rustkey-menu-tests.XXXXXX")"
settings="$(mktemp "${TMPDIR:-/tmp}/rustkey-settings-tests.XXXXXX")"
updates="$(mktemp "${TMPDIR:-/tmp}/rustkey-update-tests.XXXXXX")"
daily="$(mktemp "${TMPDIR:-/tmp}/rustkey-daily-update-tests.XXXXXX")"
install="$(mktemp "${TMPDIR:-/tmp}/rustkey-update-install-tests.XXXXXX")"
modes="$(mktemp "${TMPDIR:-/tmp}/rustkey-app-mode-tests.XXXXXX")"
learned="$(mktemp "${TMPDIR:-/tmp}/rustkey-learned-tests.XXXXXX")"
backup="$(mktemp "${TMPDIR:-/tmp}/rustkey-settings-backup-tests.XXXXXX")"
watchdog="$(mktemp "${TMPDIR:-/tmp}/rustkey-watchdog-tests.XXXXXX")"
single="$(mktemp "${TMPDIR:-/tmp}/rustkey-single-instance-tests.XXXXXX")"
layout="$(mktemp "${TMPDIR:-/tmp}/rustkey-key-layout-tests.XXXXXX")"
processor="$(mktemp "${TMPDIR:-/tmp}/rustkey-key-processor-tests.XXXXXX")"
notices="$(mktemp "${TMPDIR:-/tmp}/rustkey-about-notices-tests.XXXXXX")"
methods="$(mktemp "${TMPDIR:-/tmp}/rustkey-input-method-tests.XXXXXX")"
language="$(mktemp "${TMPDIR:-/tmp}/rustkey-interface-language-tests.XXXXXX")"
abbreviations="$(mktemp "${TMPDIR:-/tmp}/rustkey-abbreviations-tests.XXXXXX")"
capitalize="$(mktemp "${TMPDIR:-/tmp}/rustkey-no-sentence-capital-tests.XXXXXX")"
switch="$(mktemp "${TMPDIR:-/tmp}/rustkey-switch-shortcut-tests.XXXXXX")"
shortcutSettings="$(mktemp "${TMPDIR:-/tmp}/rustkey-shortcut-settings-tests.XXXXXX")"
secureOwner="$(mktemp "${TMPDIR:-/tmp}/rustkey-secure-input-owner-tests.XXXXXX")"
trap 'rm -f "$strategy" "$injector" "$route" "$menu" "$settings" "$updates" "$daily" "$install" "$modes" "$learned" "$backup" "$watchdog" "$single" "$layout" "$processor" "$notices" "$methods" "$language" "$abbreviations" "$capitalize" "$switch" "$shortcutSettings" "$secureOwner"' EXIT

swiftc -O $injection_strategy_sources macos/Tests/InjectionStrategyTests.swift -o "$strategy"
"$strategy"

swiftc -O $injection_strategy_sources macos/Sources/Input/TextInjector.swift macos/Tests/TextInjectorTests.swift -o "$injector"
"$injector"

swiftc -O macos/Sources/Input/InputRoute.swift $test_support macos/Tests/InputRouteTests.swift -framework WebKit -o "$route"
"$route"

swiftc -O macos/Sources/App/UpdateCheck.swift $test_support macos/Tests/DailyUpdateCheckTests.swift -o "$daily"
"$daily"

swiftc -O macos/Sources/App/UpdateCheck.swift macos/Sources/App/UpdateInstall.swift macos/Tests/Support/LoopbackServer.swift $test_support macos/Tests/UpdateInstallTests.swift \
  -framework Security -o "$install"
"$install"

swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o "$watchdog"
"$watchdog"

swiftc -O macos/Sources/System/SecureInputOwner.swift $test_support macos/Tests/SecureInputOwnerTests.swift \
  -framework AppKit -framework IOKit -o "$secureOwner"
"$secureOwner"

cargo build --release --manifest-path rust/ffi/Cargo.toml
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $menu_sources \
  $test_support macos/Tests/MenuTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$menu"
"$menu"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $settings_window_sources \
  $test_support macos/Tests/SettingsWindowTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$settings"
"$settings"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $settings_window_sources \
  macos/Tests/Support/LoopbackServer.swift \
  $test_support macos/Tests/UpdateCheckTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$updates"
"$updates"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $settings_window_sources \
  $test_support macos/Tests/InterfaceLanguageTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$language"
"$language" all

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $app_state_sources \
  $test_support macos/Tests/AppModesTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework CoreGraphics \
  -o "$modes"
"$modes"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $app_state_sources \
  $test_support macos/Tests/LearnedWordsTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$learned"
"$learned"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $app_state_sources \
  macos/Sources/System/SettingsBackup.swift \
  $test_support macos/Tests/SettingsBackupTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$backup"
"$backup"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $app_state_sources \
  $test_support macos/Tests/AbbreviationsTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$abbreviations"
"$abbreviations" all

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $app_state_sources \
  $test_support macos/Tests/NoSentenceCapitalTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$capitalize"
"$capitalize"

swiftc -O macos/Sources/System/ModeShortcut.swift $test_support macos/Tests/SwitchShortcutTests.swift -o "$switch"
"$switch"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $menu_sources \
  $test_support macos/Tests/ShortcutSettingsTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$shortcutSettings"
"$shortcutSettings"

sh ./scripts/test-login-item.sh
sh ./scripts/test-app-list.sh
swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h $app_state_sources $test_support macos/Tests/InputMethodTests.swift -L rust/target/release -lrustkey_ffi -o "$methods"
"$methods"

swiftc -O macos/Sources/App/AboutNotices.swift $test_support macos/Tests/AboutNoticesTests.swift -o "$notices"
"$notices"
sh ./scripts/test-notices.sh
sh ./scripts/test-localization.sh

swiftc -O macos/Sources/Input/KeyLayout.swift macos/Sources/Input/InputRoute.swift macos/Tests/KeyLayoutTests.swift -framework Carbon -o "$layout"
"$layout"
swiftc -O macos/Sources/Input/KeyLayout.swift macos/Sources/Input/InputRoute.swift $test_support macos/Tests/KeyLayoutReviewTests.swift -framework Carbon -o "$layout"
"$layout"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  $key_processor_sources \
  $app_state_sources \
  macos/Tests/KeyProcessorTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework Carbon -framework AppKit \
  -o "$processor"
"$processor"

swiftc -O macos/Sources/System/SingleInstance.swift macos/Tests/SingleInstanceTests.swift -o "$single"
"$single"
swiftc -O macos/Sources/System/SingleInstance.swift $test_support macos/Tests/SingleInstanceOrderTests.swift -o "$single"
"$single"

sh ./scripts/test-input-controller.sh
sh ./scripts/test-shared-settings.sh
sh ./scripts/test-input-method-bundle.sh

sh ./scripts/test-globe.sh

sh ./scripts/test-site-demo.sh

sh ./scripts/test-menu-icon.sh
sh ./scripts/test-icon.sh

sh ./scripts/test-signing.sh
sh ./scripts/test-staple.sh
sh ./scripts/test-ffi-unit-repeat.sh

sh ./scripts/test-universal.sh

sh ./scripts/test-release.sh

sh ./scripts/test-acceptance-run-dirs.sh
