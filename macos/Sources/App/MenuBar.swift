import AppKit
import ApplicationServices
import Carbon
import Combine

final class MenuBar: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let state: AppState
    private let updates: UpdateChecker
    private let openSettings: () -> Void
    private let showUpdates: () -> Void
    private var modeObserver: AnyCancellable?
    private var badges: [StatusMark.Badge: NSImage] = [:]
    private let inputMethod = CurrentInputMethod()
    private let typing = TypingBlockMonitor(
        trusted: { AXIsProcessTrusted() },
        secure: { IsSecureEventInputEnabled() },
        holder: { SecureInputOwner.current() }
    )

    init(state: AppState, updates: UpdateChecker, openSettings: @escaping () -> Void, showUpdates: @escaping () -> Void) {
        self.state = state
        self.updates = updates
        self.openSettings = openSettings
        self.showUpdates = showUpdates
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        for badge in StatusMark.Badge.allCases {
            badges[badge] = Bundle.main.url(forResource: badge.resource, withExtension: "svg").flatMap(StatusMark.load)
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        modeObserver = StatusMark.contents(of: state, blocks: typing.$block.eraseToAnyPublisher(), badges: badges)
            .sink { [weak self] shown in
                self?.apply(shown)
            }
    }

    /// macOS announces neither Secure Input nor the Accessibility grant, so the tap's watchdog
    /// calls this about once a second: two cheap reads, skipped while the menu is open.
    func refreshTypingBlock() {
        typing.refresh()
    }

    func menuWillOpen(_ menu: NSMenu) {
        typing.menuOpened()
    }

    func menuDidClose(_ menu: NSMenu) {
        typing.menuClosed()
    }

    private func apply(_ shown: StatusMark.Shown) {
        switch shown.content {
        case .image(let image):
            statusItem.button?.title = ""
            statusItem.button?.image = image
        case .title(let title):
            statusItem.button?.image = nil
            statusItem.button?.title = title
        }
        statusItem.button?.setAccessibilityLabel(StatusMark.accessibilityLabel(for: shown.mode, block: shown.block))
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if let notice = PermissionNotice.forTrust(AXIsProcessTrusted()) {
            let title = NSMenuItem(title: notice.title, action: nil, keyEquivalent: "")
            title.isEnabled = false
            menu.addItem(title)
            for line in PermissionNotice.menuHints {
                let hint = NSMenuItem(title: line, action: nil, keyEquivalent: "")
                hint.isEnabled = false
                menu.addItem(hint)
            }
            let open = NSMenuItem(
                title: PermissionNotice.openSettingsTitle,
                action: #selector(openAccessibilitySettings),
                keyEquivalent: ""
            )
            open.target = self
            menu.addItem(open)
            menu.addItem(.separator())
        }

        let vietnamese = NSMenuItem(
            title: NSLocalizedString("Vietnamese (VI)", comment: "Menu item"),
            action: #selector(useVietnamese),
            keyEquivalent: ""
        )
        vietnamese.target = self
        vietnamese.state = state.mode == .vietnamese ? .on : .off
        menu.addItem(vietnamese)

        let english = NSMenuItem(
            title: NSLocalizedString("English (EN)", comment: "Menu item"),
            action: #selector(useEnglish),
            keyEquivalent: ""
        )
        english.target = self
        english.state = state.mode == .english ? .on : .off
        menu.addItem(english)

        if let hint = ShortcutHint.title(for: state.shortcuts, key: state.keyName) {
            let shortcut = NSMenuItem(title: hint, action: nil, keyEquivalent: "")
            shortcut.isEnabled = false
            menu.addItem(shortcut)
        }

        menu.addItem(.separator())
        for entry in InputMethodMenu.entries {
            let item = NSMenuItem(title: entry.title, action: #selector(useInputMethod(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = entry.method.rawValue
            item.state = InputMethodMenu.isChecked(entry.method, in: state) ? .on : .off
            menu.addItem(item)
        }

        if let notice = typing.secureNotice() {
            menu.addItem(.separator())
            let lock = NSMenuItem(title: notice.title, action: nil, keyEquivalent: "")
            lock.image = NSImage(systemSymbolName: "lock.fill", accessibilityDescription: nil)
            lock.isEnabled = false
            menu.addItem(lock)
            let hint = NSMenuItem(title: notice.hint, action: nil, keyEquivalent: "")
            hint.isEnabled = false
            menu.addItem(hint)
        }

        if let notice = InputMethodNotice.forInputMethod(inputMethod.passThroughName()) {
            menu.addItem(.separator())
            let item = NSMenuItem(title: notice.title, action: nil, keyEquivalent: "")
            item.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)
            item.isEnabled = false
            menu.addItem(item)
            let hint = NSMenuItem(title: notice.hint, action: nil, keyEquivalent: "")
            hint.isEnabled = false
            menu.addItem(hint)
        }

        menu.addItem(.separator())
        if let notice = UpdateNotice.menuItem(for: updates.status, installs: updates.canUpdate) {
            let action = notice.installs ? #selector(installUpdate) : #selector(openDownload(_:))
            let download = NSMenuItem(title: notice.title, action: action, keyEquivalent: "")
            download.target = self
            download.representedObject = notice.url
            menu.addItem(download)
        }
        let settings = NSMenuItem(
            title: NSLocalizedString("Settings…", comment: "Menu item"),
            action: #selector(openSettingsAction),
            keyEquivalent: ""
        )
        settings.target = self
        menu.addItem(settings)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: NSLocalizedString("Quit Rustkey", comment: "Menu item"), action: #selector(quit), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)
    }

    @objc private func useVietnamese() {
        state.setMode(.vietnamese)
    }

    @objc private func useEnglish() {
        state.setMode(.english)
    }

    @objc private func useInputMethod(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let method = InputMethod(rawValue: raw) {
            InputMethodMenu.choose(method, in: state)
        }
    }

    @objc private func openAccessibilitySettings() {
        NSWorkspace.shared.open(PermissionNotice.accessibilityMissing.settingsURL)
    }

    @objc private func openDownload(_ sender: NSMenuItem) {
        if let url = sender.representedObject as? URL {
            NSWorkspace.shared.open(url)
        }
    }

    // General shows the progress and any failure.
    @objc private func installUpdate() {
        updates.update()
        showUpdates()
    }

    @objc private func openSettingsAction() {
        openSettings()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
