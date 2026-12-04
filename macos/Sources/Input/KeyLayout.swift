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
