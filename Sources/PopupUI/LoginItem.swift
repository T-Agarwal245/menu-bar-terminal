import Foundation
import ServiceManagement

/// Opening at login through macOS's own login items, so the setting appears
/// in System Settings → General → Login Items and the user can change it there.
@MainActor enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    /// Turns opening at login on or off. Returns a message for the user when
    /// macOS needs approval or refuses, or nil on success.
    static func setEnabled(_ enabled: Bool) -> String? {
        let service = SMAppService.mainApp
        do {
            if enabled {
                try service.register()
                if service.status == .requiresApproval {
                    SMAppService.openSystemSettingsLoginItems()
                    return "Allow Menu Bar Terminal in Login Items to open it at login."
                }
            } else {
                try service.unregister()
            }
            return nil
        } catch {
            if enabled, service.status == .requiresApproval {
                SMAppService.openSystemSettingsLoginItems()
                return "Allow Menu Bar Terminal in Login Items to open it at login."
            }
            return "Could not change Open at Login: \(error.localizedDescription)"
        }
    }
}
