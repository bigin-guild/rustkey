import Carbon
import CoreGraphics
import Foundation

final class EventTapManager {
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private let processor = KeyProcessor()

    func start() -> Bool {
        // The tapDisabledBy* events reach the callback regardless of this mask;
        // `handle` re-enables the tap when it sees them.
        let mask = 1 << CGEventType.keyDown.rawValue
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: EventTapManager.callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }
        self.tap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            processor.reset()
            return Unmanaged.passUnretained(event)
        }

        // Our own injected keystrokes must never be processed again.
        if event.getIntegerValueField(.eventSourceUserData) == TextInjector.marker {
            return Unmanaged.passUnretained(event)
        }

        if type == .keyDown {
            let keycode = UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
            let secure = IsSecureEventInputEnabled()
            if processor.process(keycode: keycode, flags: event.flags.rawValue, secure: secure) {
                return nil
            }
        }
        return Unmanaged.passUnretained(event)
    }

    private static let callback: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else {
            return Unmanaged.passUnretained(event)
        }
        let manager = Unmanaged<EventTapManager>.fromOpaque(userInfo).takeUnretainedValue()
        return manager.handle(type: type, event: event)
    }
}
