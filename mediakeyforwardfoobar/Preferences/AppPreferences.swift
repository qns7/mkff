import Foundation
import Observation

enum PauseMode: Int {
    case none   = 0
    case paused = 1
}

@Observable
final class AppPreferences {

    private enum Keys {
        static let pause           = "user_pause_option"
        static let hideFromMenuBar = "user_hide_from_menu_bar_option"
    }

    var pauseMode: PauseMode {
        didSet { UserDefaults.standard.set(pauseMode.rawValue, forKey: Keys.pause) }
    }

    var hideFromMenuBar: Bool {
        didSet { UserDefaults.standard.set(hideFromMenuBar, forKey: Keys.hideFromMenuBar) }
    }

    init() {
        let defaults = UserDefaults.standard
        self.pauseMode      = PauseMode(rawValue: defaults.integer(forKey: Keys.pause)) ?? .none
        self.hideFromMenuBar = defaults.bool(forKey: Keys.hideFromMenuBar)
    }
}
