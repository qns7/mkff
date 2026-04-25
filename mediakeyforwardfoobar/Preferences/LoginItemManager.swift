import ServiceManagement

enum LoginItemManager {

    static var isLoginItem: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func toggle() {
        do {
            if isLoginItem {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            // SMAppService can fail if the user denies; menu re-checks on next open.
        }
    }

    static func ensureRegistered() {
        if !isLoginItem {
            try? SMAppService.mainApp.register()
        }
    }
}
