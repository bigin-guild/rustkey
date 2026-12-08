import Carbon

/// The character each key prints on a keyboard layout for each Shift and Caps
/// Lock state, so AZERTY or Dvorak letters reach the engine as the user sees
/// them and a word end is judged by what the app receives.
final class KeyLayout {
    /// A key the layout gives no single character for; never read as US.
    static let untranslatable: UInt32 = 0xFFFD

    // Indexed by Shift (1) and Caps Lock (2).
    private let tables: [[UInt32]]

    init(source: TISInputSource?, keyboardType: UInt32 = UInt32(LMGetKbdType())) {
        tables = (0..<4).map { state in
            Self.table(for: source, keyboardType: keyboardType, shift: state & 1 != 0, capsLock: state & 2 != 0)
        }
    }

    /// 0 only when there is no layout data at all; the engine then reads the key as US.
    func character(for keycode: UInt16, shift: Bool = false, capsLock: Bool = false) -> UInt32 {
        let table = tables[(shift ? 1 : 0) | (capsLock ? 2 : 0)]
        return Int(keycode) < table.count ? table[Int(keycode)] : 0
    }

    // Built once per layout, so the key path is a table lookup.
    private static func table(for source: TISInputSource?, keyboardType: UInt32, shift: Bool, capsLock: Bool) -> [UInt32] {
        guard let source, let raw = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else {
            return []
        }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue() as Data
        let modifiers = (shift ? UInt32((shiftKey >> 8) & 0xFF) : 0) | (capsLock ? UInt32((alphaLock >> 8) & 0xFF) : 0)
        return data.withUnsafeBytes { bytes -> [UInt32] in
            guard let layout = bytes.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else {
                return []
            }
            return (0..<128).map { keycode in
                var deadKeys: UInt32 = 0
                var length = 0
                var chars = [UniChar](repeating: 0, count: 4)
                let status = UCKeyTranslate(
                    layout,
                    UInt16(keycode),
                    UInt16(kUCKeyActionDown),
                    modifiers,
                    keyboardType,
                    OptionBits(kUCKeyTranslateNoDeadKeysMask),
                    &deadKeys,
                    chars.count,
                    &length,
                    &chars
                )
                guard status == noErr, length == 1, chars[0] != 0 else {
                    return untranslatable
                }
                return UInt32(chars[0])
            }
        }
    }
}

/// The active layout, re-read on every key: a menu-bar app is never active,
/// so the system's layout-change notification can arrive late or not at all.
final class CurrentKeyLayout {
    private let currentSource: () -> TISInputSource?
    private let keyboardType: () -> UInt32
    private var source: TISInputSource?
    private var type: UInt32
    private var layout: KeyLayout
    private var switched = false

    init(
        currentSource: @escaping () -> TISInputSource? = { TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue() },
        keyboardType: @escaping () -> UInt32 = { UInt32(LMGetKbdType()) }
    ) {
        self.currentSource = currentSource
        self.keyboardType = keyboardType
        source = currentSource()
        type = keyboardType()
        layout = KeyLayout(source: source, keyboardType: type)
    }

    /// True once after the layout or the keyboard type changed.
    func changed() -> Bool {
        refresh()
        defer { switched = false }
        return switched
    }

    func character(for keycode: UInt16, shift: Bool, capsLock: Bool = false) -> UInt32 {
        refresh()
        return layout.character(for: keycode, shift: shift, capsLock: capsLock)
    }

    private func refresh() {
        let now = currentSource()
        let nowType = keyboardType()
        guard now != source || nowType != type else {
            return
        }
        source = now
        type = nowType
        layout = KeyLayout(source: now, keyboardType: nowType)
        switched = true
    }
}

/// Chinese, Japanese and Korean input methods compose text from the keys
/// themselves, so Rustkey must not transform those keys first.
enum InputMethodPassThrough {
    private static let cjk: Set<String> = ["zh", "ja", "ko", "yue"]

    static func applies(type: String, languages: [String]) -> Bool {
        guard type != kTISTypeKeyboardLayout as String,
              let first = languages.first,
              let base = first.split(whereSeparator: { $0 == "-" || $0 == "_" }).first else {
            return false
        }
        return cjk.contains(String(base))
    }

    static func applies(to source: TISInputSource) -> Bool {
        let type = property(source, kTISPropertyInputSourceType) as? String ?? ""
        let languages = property(source, kTISPropertyInputSourceLanguages) as? [String] ?? []
        return applies(type: type, languages: languages)
    }

    static func name(of source: TISInputSource) -> String? {
        property(source, kTISPropertyLocalizedName) as? String
    }

    private static func property(_ source: TISInputSource, _ key: CFString) -> AnyObject? {
        guard let raw = TISGetInputSourceProperty(source, key) else {
            return nil
        }
        return Unmanaged<AnyObject>.fromOpaque(raw).takeUnretainedValue()
    }
}

/// The active input method when keys must pass through, re-read on every key
/// for the same reason as `CurrentKeyLayout`.
final class CurrentInputMethod {
    private let currentSource: () -> TISInputSource?
    private let isRustkey: (TISInputSource) -> Bool
    private var source: TISInputSource?
    private var passes = false
    private var rustkey = false

    init(
        currentSource: @escaping () -> TISInputSource? = { TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() },
        isRustkey: @escaping (TISInputSource) -> Bool = CurrentInputMethod.isRustkeySource
    ) {
        self.currentSource = currentSource
        self.isRustkey = isRustkey
    }

    static func isRustkeySource(_ source: TISInputSource) -> Bool {
        guard let raw = TISGetInputSourceProperty(source, kTISPropertyBundleID) else {
            return false
        }
        return Unmanaged<AnyObject>.fromOpaque(raw).takeUnretainedValue() as? String == InputRoute.inputMethodBundleID
    }

    /// Whether Rustkey's own input source is the selected one.
    func rustkeySelected() -> Bool {
        refresh()
        return rustkey
    }

    /// The input method's name while keys pass through, else nil.
    func passThroughName() -> String? {
        refresh()
        return passes ? source.flatMap(InputMethodPassThrough.name) : nil
    }

    func passesThrough() -> Bool {
        refresh()
        return passes
    }

    private func refresh() {
        let now = currentSource()
        guard now != source else {
            return
        }
        source = now
        passes = now.map(InputMethodPassThrough.applies) ?? false
        rustkey = now.map(isRustkey) ?? false
    }
}

/// Whether Rustkey's input source is the switch that turns Rustkey on and off: enabled,
/// and picked by the user at least once. Until then Rustkey types under any source, as before it had one.
final class InputSourceState {
    private static let adoptedKey = "rustkey.inputSourceAdopted"
    private let defaults: UserDefaults
    private let enabled: () -> Bool
    // Listing input sources is too slow for every key; macOS announces each change.
    private var cachedEnabled: Bool?
    private var observer: NSObjectProtocol?

    init(defaults: UserDefaults = .standard, enabled: @escaping () -> Bool = InputSourceState.rustkeyEnabled) {
        self.defaults = defaults
        self.enabled = enabled
        observer = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name(kTISNotifyEnabledKeyboardInputSourcesChanged as String), object: nil, queue: .main
        ) { [weak self] _ in self?.cachedEnabled = nil }
    }

    deinit {
        observer.map(DistributedNotificationCenter.default().removeObserver)
    }

    func adopted(rustkeySelected: Bool) -> Bool {
        if rustkeySelected {
            if !defaults.bool(forKey: Self.adoptedKey) {
                defaults.set(true, forKey: Self.adoptedKey)
            }
            return true
        }
        guard defaults.bool(forKey: Self.adoptedKey) else {
            return false
        }
        if cachedEnabled == nil {
            cachedEnabled = enabled()
        }
        return cachedEnabled ?? false
    }

    static func rustkeyEnabled() -> Bool {
        let filter = [kTISPropertyBundleID as String: InputRoute.inputMethodBundleID] as CFDictionary
        let sources = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource] ?? []
        return !sources.isEmpty
    }
}
