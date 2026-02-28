import Cocoa
import SwiftUI
import UserNotifications

// MARK: - AppDelegate
@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {

    // ⚠️ PITFALL: DEBE ser propiedad de clase, NO variable local
    // Si es local se dealoca al salir de applicationDidFinishLaunching
    private var statusItem: NSStatusItem!

    // ⚠️ PITFALL: settingsWindow debe ser propiedad para no dealocarse
    // y tiene que tener isReleasedWhenClosed = false
    private var settingsWindow: NSWindow?

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 1. Configurar el status bar item
        setupStatusBar()

        // 2. Pedir permisos de notificaciones
        Task {
            let granted = await NotificationManager.shared.requestAuthorization()
            if granted {
                print("AppDelegate: permisos de notificación concedidos")
                // 3. Auto-iniciar si está configurado
                if SettingsManager.shared.autoStart {
                    ReminderTimer.shared.start()
                }
            } else {
                print("AppDelegate: permisos DENEGADOS — mostrar onboarding")
                showNotificationPermissionAlert()
            }
        }
    }

    // MARK: - Status Bar Setup

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        // ✅ Usar imagen en template mode — se adapta a dark/light menu bar
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "bell.fill", accessibilityDescription: "RemindMe")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "RemindMe"
        }

        // Construir el menú
        let menu = NSMenu()

        menu.addItem(
            NSMenuItem(
                title: "Iniciar",
                action: #selector(startTimer),
                keyEquivalent: "s"
            )
        )

        menu.addItem(
            NSMenuItem(
                title: "Detener",
                action: #selector(stopTimer),
                keyEquivalent: "p"
            )
        )

        menu.addItem(NSMenuItem.separator())

        menu.addItem(
            NSMenuItem(
                title: "Ajustes…",
                action: #selector(openSettings),
                keyEquivalent: ","
            )
        )

        menu.addItem(NSMenuItem.separator())

        menu.addItem(
            NSMenuItem(
                title: "Salir",
                action: #selector(NSApplication.terminate(_:)),
                keyEquivalent: "q"
            )
        )

        // Asignar target para los selectores
        menu.items.forEach { $0.target = self }

        statusItem.menu = menu
    }

    // MARK: - Actions

    @objc private func startTimer() {
        ReminderTimer.shared.start()
    }

    @objc private func stopTimer() {
        ReminderTimer.shared.stop()
    }

    @objc func openSettings() {
        if settingsWindow == nil {
            let view = SettingsView()
            settingsWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 380, height: 560),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            settingsWindow?.contentView = NSHostingView(rootView: view)
            settingsWindow?.title = "RemindMe — Ajustes"
            // ⚠️ PITFALL CRÍTICO: sin esto, cerrar la ventana la desaloca
            // y al intentar reabrirla crashea con EXC_BAD_ACCESS
            settingsWindow?.isReleasedWhenClosed = false
        }
        settingsWindow?.center()
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Helpers

    private func showNotificationPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = "Permisos de notificación requeridos"
        alert.informativeText = "Ve a Configuración del Sistema → Notificaciones → RemindMe y habilítalas."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Abrir Configuración")
        alert.addButton(withTitle: "Ignorar")

        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(
                URL(string: "x-apple.systempreferences:com.apple.preference.notifications")!
            )
        }
    }
}
