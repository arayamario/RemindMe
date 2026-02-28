import SwiftUI

// MARK: - SettingsView
struct SettingsView: View {

    @ObservedObject private var settings = SettingsManager.shared

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "bell.fill")
                    .foregroundColor(.accentColor)
                Text("RemindMe")
                    .font(.headline)
                Spacer()
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // MARK: APPLICATION
                    sectionHeader("APPLICATION")

                    settingRow("Iniciar al abrir") {
                        Toggle("", isOn: $settings.startOnLaunch)
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }

                    settingRow("Auto-iniciar timer") {
                        Toggle("", isOn: $settings.autoStart)
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }

                    Divider()

                    // MARK: TIMING
                    sectionHeader("TIMING")

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label("Intervalo", systemImage: "timer")
                            Spacer()
                            Text("\(settings.intervalMinutes) min")
                                .monospacedDigit()
                                .foregroundColor(.secondary)
                        }
                        Slider(
                            value: Binding(
                                get:  { Double(settings.intervalMinutes) },
                                set:  { settings.intervalMinutes = Int($0) }
                            ),
                            in: 1...60, step: 1
                        )
                        HStack {
                            Text("1 min").font(.caption).foregroundColor(.secondary)
                            Spacer()
                            Text("60 min").font(.caption).foregroundColor(.secondary)
                        }
                    }

                    settingRow("Auto-cerrar alerta") {
                        HStack {
                            Text("\(settings.autoCloseSeconds) seg")
                                .monospacedDigit()
                                .foregroundColor(.secondary)
                            Stepper("", value: $settings.autoCloseSeconds, in: 0...60)
                                .labelsHidden()
                        }
                    }

                    Divider()

                    // MARK: CUSTOMIZATION
                    sectionHeader("CUSTOMIZATION")

                    VStack(alignment: .leading, spacing: 6) {
                        Label("Mensaje", systemImage: "message")
                        TextEditor(text: $settings.message)
                            .frame(height: 70)
                            .font(.body)
                            .padding(4)
                            .background(Color(NSColor.textBackgroundColor))
                            .cornerRadius(6)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                            )
                    }

                    Divider()

                    // MARK: VISIBILITY
                    sectionHeader("VISIBILITY")

                    VStack(alignment: .leading, spacing: 6) {
                        Picker("", selection: $settings.visibility) {
                            ForEach(VisibilityMode.allCases) { mode in
                                Text(mode.label).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()

                        Text("Controla cómo aparecen los recordatorios en pantalla.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Divider()

                    // MARK: Acciones
                    HStack {
                        Button("Iniciar ahora") {
                            ReminderTimer.shared.reschedule()
                            ReminderTimer.shared.start()
                        }
                        .buttonStyle(.borderedProminent)

                        Button("Detener") {
                            ReminderTimer.shared.stop()
                        }
                        .buttonStyle(.bordered)

                        Spacer()

                        Button("Test notif.") {
                            Task { @MainActor in
                                NotificationManager.shared.scheduleReminder(
                                    message: settings.message,
                                    inSeconds: 1
                                )
                            }
                        }
                        .buttonStyle(.bordered)
                    }

                }
                .padding()
            }
        }
        .frame(width: 380)
        .background(Color(NSColor.windowBackgroundColor))
    }

    // MARK: - Helpers

    @ViewBuilder
    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(.secondary)
            .padding(.top, 4)
    }

    @ViewBuilder
    private func settingRow<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(label)
            Spacer()
            content()
        }
    }
}

// MARK: - Preview
#if DEBUG
struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
            .preferredColorScheme(.light)
        SettingsView()
            .preferredColorScheme(.dark)
    }
}
#endif
