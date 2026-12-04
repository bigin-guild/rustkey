import AppKit
import Carbon
import Combine

final class MenuBar: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let state: AppState
    private let openSettings: () -> Void
    private var modeObserver: AnyCancellable?
    private var mark: NSImage?

    init(state: AppState, openSettings: @escaping () -> Void) {
        self.state = state
        self.openSettings = openSettings
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        mark = Bundle.main.url(forResource: "StatusMark", withExtension: "svg").flatMap(StatusMark.load)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        // @Published emits the new mode before the property is set, so the
        // title is built from the emitted value, not from `state.mode`.
        modeObserver = state.$mode.sink { [weak self] mode in
            self?.apply(mode)
        }
    }

    private func apply(_ mode: InputMode) {
        if let mark {
            statusItem.button?.image = StatusMark.image(for: mode, mark: mark)
        } else {
            statusItem.button?.title = StatusMark.title(for: mode)
        }
        statusItem.button?.setAccessibilityLabel(AppState.statusAccessibilityLabel(for: mode))
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let vietnamese = NSMenuItem(
            title: "Vietnamese (VI)",
            action: #selector(useVietnamese),
            keyEquivalent: ""
        )
        vietnamese.target = self
        vietnamese.state = state.mode == .vietnamese ? .on : .off
        menu.addItem(vietnamese)

        let english = NSMenuItem(
            title: "English (EN)",
            action: #selector(useEnglish),
            keyEquivalent: ""
        )
        english.target = self
        english.state = state.mode == .english ? .on : .off
        menu.addItem(english)

        if let hint = ShortcutHint.title(for: state.shortcuts) {
            let shortcut = NSMenuItem(title: hint, action: nil, keyEquivalent: "")
            shortcut.isEnabled = false
            menu.addItem(shortcut)
        }

        if let notice = SecureInputNotice.forSecureInput(IsSecureEventInputEnabled()) {
            menu.addItem(.separator())
            let lock = NSMenuItem(title: notice.title, action: nil, keyEquivalent: "")
            lock.image = NSImage(systemSymbolName: "lock.fill", accessibilityDescription: nil)
            lock.isEnabled = false
            menu.addItem(lock)
            let hint = NSMenuItem(title: notice.hint, action: nil, keyEquivalent: "")
            hint.isEnabled = false
            menu.addItem(hint)
        }

        menu.addItem(.separator())
        let settings = NSMenuItem(
            title: "Settings…",
            action: #selector(openSettingsAction),
            keyEquivalent: ""
        )
        settings.target = self
        menu.addItem(settings)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Rustkey", action: #selector(quit), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)
    }

    @objc private func useVietnamese() {
        state.setMode(.vietnamese)
    }

    @objc private func useEnglish() {
        state.setMode(.english)
    }

    @objc private func openSettingsAction() {
        openSettings()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
