import Foundation

// MARK: - ReminderTimer
/// Maneja el ciclo de scheduling de recordatorios.
/// ⚠️ PITFALL: Timer DEBE vivir en el main thread (RunLoop.main).
@MainActor
final class ReminderTimer {

    static let shared = ReminderTimer()

    private var timer: Timer?
    private(set) var isRunning = false

    private init() {}

    // MARK: - Control

    func start() {
        guard !isRunning else { return }
        reschedule()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isRunning = false
        NotificationManager.shared.cancelAll()
        print("ReminderTimer: detenido")
    }

    /// Reinicia el ciclo con el intervalo actual de SettingsManager.
    /// Llamar siempre que cambie intervalMinutes o message.
    func reschedule() {
        timer?.invalidate()

        let settings  = SettingsManager.shared
        let interval  = TimeInterval(settings.intervalMinutes * 60)
        let message   = settings.message

        // ⚠️ PITFALL: Timer en main thread — RunLoop.main es explícito y seguro
        timer = Timer.scheduledTimer(
            withTimeInterval: interval,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor in
                self?.fireReminder(message: message)
            }
        }
        RunLoop.main.add(timer!, forMode: .common)
        isRunning = true

        print("ReminderTimer: próximo recordatorio en \(settings.intervalMinutes) min")
    }

    // MARK: - Privado

    private func fireReminder(message: String) {
        // Mostrar notificación inmediatamente (trigger de 1s)
        NotificationManager.shared.scheduleReminder(
            message: message,
            inSeconds: 1
        )
    }
}
