import Foundation
import Combine

// MARK: - Claves de UserDefaults
private enum Keys {
    static let intervalMinutes  = "intervalMinutes"
    static let message          = "message"
    static let autoCloseSeconds = "autoCloseSeconds"
    static let startOnLaunch    = "startOnLaunch"
    static let autoStart        = "autoStart"
    static let visibility       = "visibility"
}

// MARK: - Visibility Mode
enum VisibilityMode: String, CaseIterable, Identifiable {
    case show    = "show"
    case hide    = "hide"
    case overlay = "overlay"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .show:    return "Mostrar"
        case .hide:    return "Ocultar"
        case .overlay: return "Overlay"
        }
    }
}

// MARK: - SettingsManager
/// Fuente única de verdad para las preferencias de la app.
/// Usa UserDefaults.standard. Publicado para que SwiftUI reaccione.
final class SettingsManager: ObservableObject {

    static let shared = SettingsManager()

    private let defaults = UserDefaults.standard

    @Published var intervalMinutes: Int {
        didSet { defaults.set(intervalMinutes, forKey: Keys.intervalMinutes) }
    }

    @Published var message: String {
        didSet { defaults.set(message, forKey: Keys.message) }
    }

    @Published var autoCloseSeconds: Int {
        didSet { defaults.set(autoCloseSeconds, forKey: Keys.autoCloseSeconds) }
    }

    @Published var startOnLaunch: Bool {
        didSet {
            defaults.set(startOnLaunch, forKey: Keys.startOnLaunch)
            LoginItemManager.shared.setEnabled(startOnLaunch)
        }
    }

    @Published var autoStart: Bool {
        didSet { defaults.set(autoStart, forKey: Keys.autoStart) }
    }

    @Published var visibility: VisibilityMode {
        didSet { defaults.set(visibility.rawValue, forKey: Keys.visibility) }
    }

    private init() {
        // Defaults razonables la primera vez
        let visibilityRaw = defaults.string(forKey: Keys.visibility) ?? VisibilityMode.show.rawValue

        intervalMinutes  = defaults.object(forKey: Keys.intervalMinutes) != nil
            ? defaults.integer(forKey: Keys.intervalMinutes) : 15
        message          = defaults.string(forKey: Keys.message) ?? "Time for your 15-minute check-in! 👋"
        autoCloseSeconds = defaults.object(forKey: Keys.autoCloseSeconds) != nil
            ? defaults.integer(forKey: Keys.autoCloseSeconds) : 5
        startOnLaunch    = defaults.bool(forKey: Keys.startOnLaunch)
        autoStart        = defaults.bool(forKey: Keys.autoStart)
        visibility       = VisibilityMode(rawValue: visibilityRaw) ?? .show
    }
}
