import Cocoa

/// Controls foobar2000 (com.foobar2000.mac) by posting keyboard events directly
/// to its process (postToPid), using its default global hotkeys:
///   Play/Pause → Ctrl+Shift+Opt+Cmd+F8  (virtual key 100)
///   Next       → Ctrl+Shift+Opt+Cmd+F9  (virtual key 101)
///   Previous   → Ctrl+Shift+Opt+Cmd+F7  (virtual key 98)
final class FoobarBridge {

    private static let bundleID = "com.foobar2000.mac"

    private static let allModifiers: CGEventFlags = [
        .maskControl, .maskShift, .maskAlternate, .maskCommand
    ]

    private var app: NSRunningApplication? {
        NSWorkspace.shared.runningApplications.first {
            $0.bundleIdentifier == Self.bundleID
        }
    }

    var isRunning: Bool { app != nil }

    func playPause()     { sendKey(code: 100) }
    func nextTrack()     { sendKey(code: 101) }
    func previousTrack() { sendKey(code: 98)  }

    private func sendKey(code: CGKeyCode) {
        guard let pid = app?.processIdentifier else { return }
        let down = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true)
        let up   = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: false)
        down?.flags = Self.allModifiers
        up?.flags   = Self.allModifiers
        down?.postToPid(pid)
        up?.postToPid(pid)
    }
}
