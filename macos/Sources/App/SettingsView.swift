import AppKit
import SwiftUI

enum SettingsTab: CaseIterable {
    case general
    case typing
    case shortcuts
    case learnedWords

    var title: String {
        switch self {
        case .general: return "General"
        case .typing: return "Typing"
        case .shortcuts: return "Shortcuts"
        case .learnedWords: return "Learned Words"
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .typing: return "keyboard"
        case .shortcuts: return "command"
        case .learnedWords: return "book"
        }
    }

    @MainActor
    func pane(state: AppState) -> AnyView {
        switch self {
        case .general: return AnyView(GeneralPane(state: state))
        case .typing: return AnyView(TypingPane(state: state))
        case .shortcuts: return AnyView(ShortcutsPane(state: state))
        case .learnedWords: return AnyView(LearnedWordsPane(state: state))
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

    init(state: AppState) {
        tabs.tabStyle = .toolbar
        for tab in SettingsTab.allCases {
            let pane = NSHostingController(rootView: tab.pane(state: state))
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
    }

    required init?(coder: NSCoder) {
        fatalError("SettingsWindowController is never loaded from a nib")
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
