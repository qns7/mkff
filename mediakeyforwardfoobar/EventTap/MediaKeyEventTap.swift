import Cocoa
import CoreGraphics

/// Intercepts system media key events via a CGEventTap.
/// Returning nil from the callback consumes the event — no other app sees it.
final class MediaKeyEventTap {

    var onMediaKeyEvent: ((MediaKeyEvent) -> Void)?

    private var eventPort: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var isListening = false
    private var healthCheckTimer: Timer?

    deinit {
        stopListening()
        runLoopSource = nil
        eventPort = nil
    }

    // MARK: - Setup

    @discardableResult
    func createTap() -> Bool {
        let userInfo = Unmanaged.passUnretained(self).toOpaque()

        eventPort = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(1 << NX_SYSDEFINED),
            callback: mediaKeyTapCallback,
            userInfo: userInfo
        )

        if eventPort == nil {
            eventPort = CGEvent.tapCreate(
                tap: .cghidEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: CGEventMask(NX_SYSDEFINEDMASK),
                callback: mediaKeyTapCallback,
                userInfo: userInfo
            )
        }

        guard let port = eventPort else { return false }
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        return true
    }

    // MARK: - Listening Control

    func startListening() {
        guard let source = runLoopSource, !isListening else { return }
        let runLoop = CFRunLoopGetCurrent()
        if !CFRunLoopContainsSource(runLoop, source, .commonModes) {
            CFRunLoopAddSource(runLoop, source, .commonModes)
        }
        isListening = true
        startHealthCheck()
    }

    func stopListening() {
        healthCheckTimer?.invalidate()
        healthCheckTimer = nil
        guard let source = runLoopSource, isListening else { return }
        let runLoop = CFRunLoopGetCurrent()
        if CFRunLoopContainsSource(runLoop, source, .commonModes) {
            CFRunLoopRemoveSource(runLoop, source, .commonModes)
        }
        isListening = false
    }

    private func startHealthCheck() {
        healthCheckTimer?.invalidate()
        healthCheckTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            guard let self, let port = self.eventPort else { return }
            if !CGEvent.tapIsEnabled(tap: port) {
                CGEvent.tapEnable(tap: port, enable: true)
            }
        }
    }

    // MARK: - Callback

    fileprivate func handleRawEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let port = eventPort { CGEvent.tapEnable(tap: port, enable: true) }
            return Unmanaged.passUnretained(event)
        }

        guard type.rawValue == UInt32(NX_SYSDEFINED) else {
            return Unmanaged.passUnretained(event)
        }

        guard let nsEvent = NSEvent(cgEvent: event),
              nsEvent.subtype.rawValue == kMediaKeyEventSubtype else {
            return Unmanaged.passUnretained(event)
        }

        let data1 = nsEvent.data1
        let keyCodeRaw = Int32((data1 & 0xFFFF_0000) >> 16)

        guard let keyCode = MediaKeyCode(rawValue: keyCodeRaw),
              keyCode == .play || keyCode == .fast || keyCode == .rewind ||
              keyCode == .next || keyCode == .previous else {
            return Unmanaged.passUnretained(event)
        }

        let keyFlags = data1 & 0x0000_FFFF
        let isPressed = ((keyFlags & 0xFF00) >> 8) == 0xA

        onMediaKeyEvent?(MediaKeyEvent(keyCode: keyCode, isPressed: isPressed))

        // Consume the event — nothing else sees it
        return nil
    }
}

// MARK: - C Callback

private func mediaKeyTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo else { return Unmanaged.passUnretained(event) }
    let tap = Unmanaged<MediaKeyEventTap>.fromOpaque(userInfo).takeUnretainedValue()
    return tap.handleRawEvent(proxy: proxy, type: type, event: event)
}

private let NX_SYSDEFINEDMASK: Int64 = 1 << NX_SYSDEFINED
