import Cocoa

final class StatusBarController: NSObject, NSMenuDelegate {

    private let preferences: AppPreferences
    private let eventTap: MediaKeyEventTap
    private let playerController: MediaPlayerController

    private var statusItem: NSStatusItem!
    private var foobarStatusItem: NSMenuItem!
    private var pauseItem: NSMenuItem!
    private var startupItem: NSMenuItem!

    init(preferences: AppPreferences, eventTap: MediaKeyEventTap, playerController: MediaPlayerController) {
        self.preferences = preferences
        self.eventTap = eventTap
        self.playerController = playerController
        super.init()
        setupStatusItem()
    }

    // MARK: - Setup

    private func setupStatusItem() {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"

        let menu = NSMenu()
        menu.delegate = self

        menu.addItem(withTitle: "mediakeyforwardfoobar \(version)", action: nil, keyEquivalent: "")
        menu.addItem(.separator())

        foobarStatusItem = menu.addItem(withTitle: "", action: nil, keyEquivalent: "")
        foobarStatusItem.isEnabled = false
        menu.addItem(.separator())

        pauseItem = menu.addItem(
            withTitle: String(localized: "Pause"),
            action: #selector(manualPause),
            keyEquivalent: ""
        )
        pauseItem.target = self

        menu.addItem(.separator())

        startupItem = menu.addItem(
            withTitle: String(localized: "Open at login"),
            action: #selector(toggleStartupItem),
            keyEquivalent: ""
        )
        startupItem.target = self

        let hideItem = menu.addItem(
            withTitle: String(localized: "Hide from menu bar"),
            action: #selector(hideFromMenuBar),
            keyEquivalent: ""
        )
        hideItem.target = self

        menu.addItem(.separator())

        let quitItem = menu.addItem(
            withTitle: String(localized: "Quit"),
            action: #selector(quit),
            keyEquivalent: ""
        )
        quitItem.target = self

        let image = NSImage(named: "icon")
        image?.isTemplate = true

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.toolTip = "mediakeyforwardfoobar"
        statusItem.button?.image = image
        statusItem.menu = menu
        statusItem.behavior = .removalAllowed
        statusItem.isVisible = !preferences.hideFromMenuBar

        updatePauseCheckmark()
        updateStartupCheckmark()
        updateFoobarStatus()
    }

    // MARK: - Public

    func showStatusItem() {
        if preferences.hideFromMenuBar {
            preferences.hideFromMenuBar = false
            statusItem.isVisible = true
        }
    }

    // MARK: - Actions

    @objc private func manualPause() {
        if preferences.pauseMode != .paused {
            preferences.pauseMode = .paused
            eventTap.stopListening()
        } else {
            preferences.pauseMode = .none
            eventTap.startListening()
        }
        updatePauseCheckmark()
    }

    @objc private func toggleStartupItem() {
        LoginItemManager.toggle()
        updateStartupCheckmark()
    }

    @objc private func hideFromMenuBar() {
        preferences.hideFromMenuBar = true
        LoginItemManager.ensureRegistered()
        statusItem.isVisible = false
    }

    @objc private func quit() {
        eventTap.stopListening()
        NSApp.terminate(nil)
    }

    // MARK: - UI State

    private func updatePauseCheckmark() {
        pauseItem.state = preferences.pauseMode == .paused ? .on : .off
    }

    private func updateStartupCheckmark() {
        startupItem.state = LoginItemManager.isLoginItem ? .on : .off
    }

    func menuWillOpen(_ menu: NSMenu) {
        updateStartupCheckmark()
        updateFoobarStatus()
    }

    private func updateFoobarStatus() {
        if playerController.foobarIsRunning {
            foobarStatusItem.title = "● foobar2000 running"
            foobarStatusItem.attributedTitle = NSAttributedString(
                string: "● foobar2000 running",
                attributes: [.foregroundColor: NSColor.secondaryLabelColor]
            )
        } else {
            foobarStatusItem.attributedTitle = NSAttributedString(
                string: "○ foobar2000 not running",
                attributes: [.foregroundColor: NSColor.tertiaryLabelColor]
            )
        }
    }
}
