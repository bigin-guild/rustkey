import AppKit
import SwiftUI

struct SettingsView: View {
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
            } header: {
                Text("Input")
            } footer: {
                Text("Used for apps without a remembered language. Terminals, IDEs and Adobe apps start in English.")
            }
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
            Section("Menu bar") {
                Toggle("Show the Rustkey mark", isOn: Binding(
                    get: { state.showMark },
                    set: { state.setShowMark($0) }
                ))
            }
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
            } header: {
                Text("Learned words")
            } footer: {
                Text("Words you Escape-roll back are stored on this Mac and never sent. Clear removes them.")
            }
        }
        .formStyle(.grouped)
        .padding(SettingsLayout.padding)
        .frame(width: SettingsLayout.windowWidth)
    }
}

enum SettingsLayout {
    static let padding: CGFloat = 20
    static let windowWidth: CGFloat = 380
    static let fallbackHeight: CGFloat = 240
}

final class SettingsWindowController: NSWindowController {
    init(state: AppState) {
        let hosting = NSHostingController(rootView: SettingsView(state: state))
        let window = NSWindow(contentViewController: hosting)
        window.title = "Rustkey Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        // NSWindow(contentViewController:) does not adopt the SwiftUI view's
        // fitting size; without this the window is a title bar with no content.
        window.contentView?.layoutSubtreeIfNeeded()
        let fitting = window.contentView?.fittingSize ?? .zero
        var size = NSSize(width: SettingsLayout.windowWidth, height: SettingsLayout.fallbackHeight)
        if fitting.width > 0 && fitting.height > 0 {
            size = fitting
        }
        window.setContentSize(size)
        super.init(window: window)
    }

    required init?(coder: NSCoder) {
        fatalError("SettingsWindowController is never loaded from a nib")
    }

    func present() {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }
}
