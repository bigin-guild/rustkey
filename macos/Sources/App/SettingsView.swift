import AppKit
import Combine
import SwiftUI

enum SettingsTab: CaseIterable {
    case general
    case typing
    case shortcuts
    case learnedWords
    case about

    var title: String {
        switch self {
        case .general: return "General"
        case .typing: return "Typing"
        case .shortcuts: return "Shortcuts"
        case .learnedWords: return "Learned Words"
        case .about: return "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .typing: return "keyboard"
        case .shortcuts: return "command"
        case .learnedWords: return "book"
        case .about: return "info.circle"
        }
    }

    @MainActor
    func pane(state: AppState, updates: UpdateChecker) -> AnyView {
        switch self {
        case .general: return AnyView(GeneralPane(state: state))
        case .typing: return AnyView(TypingPane(state: state))
        case .shortcuts: return AnyView(ShortcutsPane(state: state))
        case .learnedWords: return AnyView(LearnedWordsPane(state: state))
        case .about: return AnyView(AboutPane(updates: updates))
        }
    }
}

struct GeneralPane: View {
    @ObservedObject var state: AppState

    var body: some View {
        Form {
            Section {
                Picker("Default language", selection: Binding(
                    get: { state.defaultMode },
                    set: { state.setDefaultMode($0) }
                )) {
                    Text("Vietnamese").tag(InputMode.vietnamese)
                    Text("English").tag(InputMode.english)
                }
                .pickerStyle(.segmented)
            } footer: {
                Text("Used for apps without a remembered language. Terminals, IDEs and Adobe apps start in English.")
            }
            Section("Menu bar") {
                Toggle("Show the Rustkey mark", isOn: Binding(
                    get: { state.showMark },
                    set: { state.setShowMark($0) }
                ))
            }
        }
        .settingsPane()
    }
}

struct TypingPane: View {
    @ObservedObject var state: AppState

    var body: some View {
        Form {
            Section("Tone") {
                Picker("Style", selection: Binding(
                    get: { state.toneStyle },
                    set: { state.setToneStyle($0) }
                )) {
                    Text("Old (hòa)").tag(ToneStyle.old)
                    Text("New (hoà)").tag(ToneStyle.new)
                }
                .pickerStyle(.radioGroup)
            }
        }
        .settingsPane()
    }
}

struct ShortcutsPane: View {
    @ObservedObject var state: AppState

    var body: some View {
        Form {
            Section {
                Toggle("Option+Z", isOn: Binding(
                    get: { state.shortcuts.optionZ },
                    set: { state.setShortcuts(ShortcutSettings(optionZ: $0, globe: state.shortcuts.globe)) }
                ))
                Toggle("Globe (fn) key", isOn: Binding(
                    get: { state.shortcuts.globe },
                    set: { state.setShortcuts(ShortcutSettings(optionZ: state.shortcuts.optionZ, globe: $0)) }
                ))
            } header: {
                Text("Switch language with")
            } footer: {
                Text(ShortcutHint.globeNote)
            }
        }
        .settingsPane()
    }
}

struct LearnedWordsPane: View {
    @ObservedObject var state: AppState

    var body: some View {
        Form {
            Section {
                HStack {
                    Text(
                        state.learnedCount == 1
                            ? "1 word learned"
                            : "\(state.learnedCount) words learned"
                    )
                    Spacer()
                    Button("Clear") {
                        state.clearLearnedWords()
                    }
                    .disabled(state.learnedCount == 0)
                    .accessibilityLabel("Clear learned words")
                }
            } footer: {
                Text("Words you Escape-roll back are stored on this Mac and never sent. Clear removes them.")
            }
        }
        .settingsPane()
    }
}

enum AboutInfo {
    static let summary = "Vietnamese Telex input for macOS"
    static let license = "GNU GPL v3.0"
    static let sourceURL = URL(string: "https://github.com/bigin-io/rustkey")!

    static func versionLine(_ info: [String: Any]?) -> String {
        guard let version = info?["CFBundleShortVersionString"] as? String else {
            return "Version unknown"
        }
        guard let build = info?["CFBundleVersion"] as? String else {
            return "Version \(version)"
        }
        return "Version \(version) (\(build))"
    }
}

struct AboutPane: View {
    @ObservedObject var updates: UpdateChecker

    var body: some View {
        Form {
            Section {
                VStack {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 64, height: 64)
                        .accessibilityHidden(true)
                    Text("Rustkey")
                        .font(.headline)
                    Text(AboutInfo.versionLine(Bundle.main.infoDictionary))
                        .foregroundStyle(.secondary)
                    Text(AboutInfo.summary)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            Section {
                LabeledContent("License", value: AboutInfo.license)
                LabeledContent("Source code") {
                    Link("github.com/bigin-io/rustkey", destination: AboutInfo.sourceURL)
                }
            }
            Section {
                LabeledContent("Updates") {
                    Button("Check for Updates…") {
                        updates.check()
                    }
                    .disabled(!updates.canCheck)
                }
                if updates.status != .idle {
                    Text(updates.status.message)
                        .foregroundStyle(.secondary)
                }
                if let download = updates.status.download {
                    Link("Download", destination: download)
                        .accessibilityLabel(updates.status.downloadLabel ?? "Download")
                }
            } footer: {
                if updates.status.download != nil {
                    Text(UpdateStatus.homebrewHint)
                        .textSelection(.enabled)
                }
            }
        }
        .settingsPane()
    }
}

private extension View {
    // The window takes each pane's fitting height, so a pane never scrolls.
    func settingsPane() -> some View {
        formStyle(.grouped)
            .scrollDisabled(true)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: SettingsLayout.windowWidth)
    }
}

enum SettingsLayout {
    static let windowWidth: CGFloat = 380
}

final class SettingsTabController: NSTabViewController {
    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        fitWindow()
    }

    /// Sizes the window to the selected pane, keeping its top edge in place.
    func fitWindow() {
        guard let window = view.window,
              let pane = tabViewItems[safe: selectedTabViewItemIndex]?.viewController?.view else {
            return
        }
        pane.layoutSubtreeIfNeeded()
        let top = window.frame.maxY
        window.setContentSize(NSSize(width: SettingsLayout.windowWidth, height: pane.fittingSize.height))
        window.setFrameOrigin(NSPoint(x: window.frame.minX, y: top - window.frame.height))
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

final class SettingsWindowController: NSWindowController {
    private let tabs = SettingsTabController()
    private var statusObserver: AnyCancellable?

    init(state: AppState, updates: UpdateChecker = .live()) {
        tabs.tabStyle = .toolbar
        for tab in SettingsTab.allCases {
            let pane = NSHostingController(rootView: tab.pane(state: state, updates: updates))
            pane.title = tab.title
            let item = NSTabViewItem(viewController: pane)
            item.label = tab.title
            item.image = NSImage(systemSymbolName: tab.symbol, accessibilityDescription: tab.title)
            tabs.addTabViewItem(item)
        }
        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        super.init(window: window)
        tabs.fitWindow()
        // A result adds lines to About; the window grows once SwiftUI has laid them out.
        // VoiceOver stays on the button, so the result is announced.
        statusObserver = updates.$status.dropFirst().sink { [weak self] status in
            DispatchQueue.main.async { self?.tabs.fitWindow() }
            if let announcement = status.announcement {
                NSAccessibility.post(
                    element: NSApp as Any,
                    notification: .announcementRequested,
                    userInfo: [
                        .announcement: announcement,
                        .priority: NSAccessibilityPriorityLevel.high.rawValue,
                    ]
                )
            }
        }
    }

    required init?(coder: NSCoder) {
        fatalError("SettingsWindowController is never loaded from a nib")
    }

    var selectedTab: SettingsTab {
        SettingsTab.allCases[safe: tabs.selectedTabViewItemIndex] ?? .general
    }

    func select(_ tab: SettingsTab) {
        tabs.selectedTabViewItemIndex = SettingsTab.allCases.firstIndex(of: tab) ?? 0
    }

    func present() {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }
}

/// Builds the Settings window on first open, since its SwiftUI panes cost more memory than the rest of the app, and drops it on close.
final class SettingsPresenter {
    private let state: AppState
    private(set) var controller: SettingsWindowController?
    private var closeObserver: NSObjectProtocol?
    // A rebuilt window opens where the closed one was, as a kept window would.
    private var lastTab: SettingsTab?
    private var lastTopLeft: NSPoint?

    init(state: AppState) {
        self.state = state
    }

    func present() {
        if controller == nil {
            let controller = SettingsWindowController(state: state)
            if let lastTab {
                controller.select(lastTab)
            }
            if let lastTopLeft {
                controller.window?.setFrameTopLeftPoint(lastTopLeft)
            }
            self.controller = controller
            closeObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: controller.window,
                queue: .main
            ) { [weak self] _ in
                // AppKit still messages the window while it closes.
                DispatchQueue.main.async { self?.release() }
            }
        }
        controller?.present()
    }

    private func release() {
        // "Settings…" chosen again before this ran has shown the window again.
        guard let controller, controller.window?.isVisible != true else {
            return
        }
        lastTab = controller.selectedTab
        if let frame = controller.window?.frame {
            lastTopLeft = NSPoint(x: frame.minX, y: frame.maxY)
        }
        if let closeObserver {
            NotificationCenter.default.removeObserver(closeObserver)
        }
        closeObserver = nil
        self.controller = nil
    }
}
