import Foundation
import ServiceManagement

// MARK: - LoginItemManager
/// Maneja "Launch at Login" usando SMAppService (macOS 13+).
/// ⚠️ Solo funciona si la app corre desde un .app bundle con Info.plist válido.
/// NO funciona con `swift run` directo.
final class LoginItemManager {

    static let shared = LoginItemManager()
    private init() {}

    var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
                print("LoginItemManager: registrado para iniciar al login")
            } else {
                try SMAppService.mainApp.unregister()
                print("LoginItemManager: desregistrado")
            }
        } catch {
            print("LoginItemManager: error → \(error.localizedDescription)")
        }
    }
}
