# The Swift files each binary is compiled from, as lists for swiftc. Sourced from the
# repository root by build.sh and the test scripts; expand a list unquoted.

app_state_sources="macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift"

menu_sources="$app_state_sources macos/Sources/App/MenuContent.swift"

settings_window_sources="$menu_sources
  macos/Sources/App/AboutNotices.swift
  macos/Sources/App/SettingsView.swift
  macos/Sources/System/SettingsBackup.swift
  macos/Sources/App/UpdateCheck.swift"

# The strategy for a browser comes from the route's list of browsers.
injection_strategy_sources="macos/Sources/Input/InjectionStrategy.swift macos/Sources/Input/InputRoute.swift"

# Without the app state, which every binary that types already lists.
key_processor_sources="macos/Sources/Input/KeyProcessor.swift
  macos/Sources/Input/TextInjector.swift
  macos/Sources/Input/KeyLayout.swift
  $injection_strategy_sources"

app_sources="macos/Sources/App/main.swift
  macos/Sources/App/MenuBar.swift
  macos/Sources/App/StatusMark.swift
  macos/Sources/App/UpdateInstall.swift
  macos/Sources/Input/EventTapManager.swift
  macos/Sources/Input/TapWatchdog.swift
  macos/Sources/System/InputMethodInstall.swift
  macos/Sources/System/SecureInputOwner.swift
  macos/Sources/System/SharedSettings.swift
  macos/Sources/System/SingleInstance.swift
  $settings_window_sources
  $key_processor_sources"

input_method_sources="macos/InputMethod/main.swift
  macos/InputMethod/InputController.swift
  macos/InputMethod/InputKeyHandler.swift
  macos/Sources/Input/InputRoute.swift
  macos/Sources/System/SharedSettings.swift
  $app_state_sources"

# The harness the tests share: the failure count, expect and check, throwaway settings and folders.
test_support="macos/Tests/Support/TestSupport.swift"
