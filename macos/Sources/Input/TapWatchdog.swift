import Foundation

/// Keeps the event tap alive: re-enables or rebuilds it, and cancels it when
/// the permission is gone or the session ends.
final class TapWatchdog {
    private let isTrusted: () -> Bool
    private let hasTap: () -> Bool
    private let isEnabled: () -> Bool
    private let reEnable: () -> Void
    private let tearDown: () -> Void
    private let rebuild: () -> Void
    private let resetBuffer: () -> Void

    private var sessionActive = true
    private var timer: Timer?

    init(
        isTrusted: @escaping () -> Bool,
        hasTap: @escaping () -> Bool,
        isEnabled: @escaping () -> Bool,
        reEnable: @escaping () -> Void,
        tearDown: @escaping () -> Void,
        rebuild: @escaping () -> Void,
        resetBuffer: @escaping () -> Void
    ) {
        self.isTrusted = isTrusted
        self.hasTap = hasTap
        self.isEnabled = isEnabled
        self.reEnable = reEnable
        self.tearDown = tearDown
        self.rebuild = rebuild
        self.resetBuffer = resetBuffer
    }

    func start() {
        guard timer == nil else {
            return
        }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick()
        }
        // Common modes keep recovery running while a menu holds the main loop.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func tick() {
        guard sessionActive else {
            return
        }
        // Trust is checked first: re-enabling a tap whose permission was just
        // revoked is the operation that can hang the system's input.
        guard isTrusted() else {
            if hasTap() {
                tearDown()
                resetBuffer()
            }
            return
        }
        guard hasTap() else {
            rebuild()
            resetBuffer()
            return
        }
        if !isEnabled() {
            reEnable()
            resetBuffer()
        }
    }

    func sessionResigned() {
        sessionActive = false
        if hasTap() {
            tearDown()
            resetBuffer()
        }
    }

    func sessionBecameActive() {
        sessionActive = true
        tick()
    }
}
