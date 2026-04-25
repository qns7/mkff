import Cocoa

@main
final class AppDelegate: NSObject, NSApplicationDelegate {

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }

    private let preferences = AppPreferences()
    private let eventTap = MediaKeyEventTap()
    private var playerController: MediaPlayerController!
    private var statusBarController: StatusBarController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        playerController = MediaPlayerController(preferences: preferences)

        guard eventTap.createTap() else {
            showAccessibilityAlert()
            exit(0)
        }

        eventTap.onMediaKeyEvent = { [weak self] event in
            DispatchQueue.main.async {
                self?.playerController.handleEvent(event)
            }
        }

        statusBarController = StatusBarController(preferences: preferences, eventTap: eventTap, playerController: playerController)

        if preferences.pauseMode != .paused {
            eventTap.startListening()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        statusBarController?.showStatusItem()
        return true
    }

    private func showAccessibilityAlert() {
        let alert = NSAlert()
        alert.messageText = "Accessibility Permission Required"
        alert.informativeText = """
            mediakeyforwardfoobar needs accessibility permission to capture media keys.

            1. Open System Settings
            2. Go to Privacy & Security → Accessibility
            3. Add mediakeyforwardfoobar to the list
            4. Restart the app
            """
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension")!
            NSWorkspace.shared.open(url)
        }
    }
}
