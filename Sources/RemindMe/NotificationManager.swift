import Foundation
import UserNotifications

// MARK: - NotificationManager
/// Wrapper sobre UNUserNotificationCenter.
/// @MainActor evita el problema de concurrencia Swift 6 con el delegate.
@MainActor
final class NotificationManager: NSObject {

    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()

    override private init() {
        super.init()
        // ⚠️ PITFALL: setear el delegate ANTES de requestAuthorization
        // Sin esto, notificaciones no aparecen cuando la app está activa
        center.delegate = self
    }

    // MARK: - Permisos

    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            return granted
        } catch {
            print("NotificationManager: error al pedir permisos → \(error)")
            return false
        }
    }

    func checkAuthorizationStatus() async -> UNAuthorizationStatus {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus
    }

    // MARK: - Scheduling

    /// Schedula UNA notificación con el intervalo configurado.
    /// ⚠️ PITFALL: siempre limpiar pending antes de re-schedulear para no acumular.
    func scheduleReminder(message: String, inSeconds seconds: TimeInterval) {
        // Limpiar anteriores para evitar acumulación
        center.removeAllPendingNotificationRequests()

        let content = UNMutableNotificationContent()
        content.title = "RemindMe"
        content.body  = message
        content.sound = .default

        // Trigger con el intervalo configurado
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(seconds, 1),  // mínimo 1 segundo (0 crashea)
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: "com.tuapp.remindme.reminder",
            content: content,
            trigger: trigger
        )

        center.add(request) { error in
            if let error = error {
                print("NotificationManager: error al agregar → \(error)")
            }
        }
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }
}

// MARK: - UNUserNotificationCenterDelegate
extension NotificationManager: UNUserNotificationCenterDelegate {

    /// ⚠️ PITFALL CRÍTICO: sin este método las notificaciones NO aparecen
    /// cuando la app está activa (menu bar apps siempre están activas).
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    /// Manejar tap en la notificación (opcional: abrir settings)
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        completionHandler()
    }
}
