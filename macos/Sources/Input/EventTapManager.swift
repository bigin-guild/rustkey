import AppKit
import Carbon
import CoreGraphics
import Foundation

final class EventTapManager {
    private struct AppIdentity: Equatable {
        let bundleID: String?
        let pid: pid_t
    }

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private let processor = KeyProcessor()
    private var frontmost = AppIdentity(bundleID: nil, pid: 0)
    private var lastKeyApp: AppIdentity?
    private var observer: NSObjectProtocol?

    var onAppChange: ((String?) -> Void)?
    var onModeToggle: (() -> Void)?
    var onEscapeWord: ((String) -> Void)?

    func start() -> Bool {
        observeFrontmost()
        processor.onEscape = { [weak self] word in
            self?.onEscapeWord?(word)
        }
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

    deinit {
        if let observer {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }

    // Caches the frontmost app so the key callback does no workspace lookup, and
    // so a mouse-driven app switch is noticed on the next key.
    private func observeFrontmost() {
        setFrontmost(NSWorkspace.shared.frontmostApplication)
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            self?.setFrontmost(app)
        }
    }

    private func setFrontmost(_ app: NSRunningApplication?) {
        frontmost = AppIdentity(
            bundleID: app?.bundleIdentifier,
            pid: app?.processIdentifier ?? 0
        )
        onAppChange?(frontmost.bundleID)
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
            switch ModeShortcut.action(
                keycode: keycode,
                flags: event.flags,
                secure: secure,
                autorepeat: event.getIntegerValueField(.keyboardEventAutorepeat)
            ) {
            case .toggle:
                processor.reset()
                onModeToggle?()
                return nil
            case .consume:
                return nil
            case .passThrough:
                break
            }
            let app = frontmost
            if app != lastKeyApp {
                // A word typed in another app must not be replaced here.
                lastKeyApp = app
                processor.reset()
            }
            if processor.process(
                keycode: keycode,
                flags: event.flags.rawValue,
                secure: secure,
                bundleID: app.bundleID,
                pid: app.pid
            ) {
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
