# RemindMe — CLAUDE.md

App de recordatorios periódicos para macOS (menu bar) e iOS.
Desarrollada en Swift + SwiftUI, sin abrir Xcode IDE (solo CLI tools + VSCode).

---

## Entorno de desarrollo

- **Mac M1** (arm64 — Apple Silicon)
- **Xcode CLI tools** instaladas (`xcode-select --install`), NO el IDE Xcode
- **VSCode** con extensión `Swift` (sswg.swift-lang)
- macOS target mínimo: **13.0 (Ventura)**
- iOS target mínimo: **16.0**
- Swift: **5.9+**

### Compilar y correr (macOS)
```bash
# Compilar
swift build -c release

# Crear .app bundle manualmente (ver build.sh)
./build.sh

# O correr en debug directo
swift run
```

---

## Arquitectura

```
RemindMe/
├── CLAUDE.md                          ← este archivo
├── build.sh                           ← script para crear .app bundle
├── Package.swift
├── Info.plist                         ← LSUIElement=YES, NSUserNotificationsUsageDescription
├── RemindMe.entitlements             ← sin sandbox para LaunchAgent
├── Sources/RemindMe/
│   ├── main.swift                     ← entry point macOS (NSApplication)
│   ├── AppDelegate.swift              ← NSStatusItem, ciclo de vida
│   ├── NotificationManager.swift      ← UNUserNotificationCenter wrapper
│   ├── ReminderTimer.swift            ← Timer + lógica de intervalo
│   ├── SettingsManager.swift          ← UserDefaults wrapper (@AppStorage)
│   ├── LoginItemManager.swift         ← SMAppService / LaunchAgent
│   └── Views/
│       ├── SettingsView.swift         ← SwiftUI settings panel
│       └── MenuBarPopover.swift       ← SwiftUI popover del menu bar
└── Resources/
    └── AppIcon.icns
```

---

## ERRORES COMUNES — leer antes de implementar

### 🔴 CRÍTICO: NSStatusItem se dealoca si es variable local

**Problema:** Si declaras `statusItem` dentro de `applicationDidFinishLaunching` como `let`, se destruye al salir del scope y el icono desaparece del menu bar.

```swift
// ❌ MAL — se dealoca inmediatamente
func applicationDidFinishLaunching(_ n: Notification) {
    let statusItem = NSStatusBar.system.statusItem(withLength: .variableLength)
}

// ✅ BIEN — propiedad de clase, vive con el AppDelegate
class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!  // propiedad de instancia
    
    func applicationDidFinishLaunching(_ n: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: .variableLength)
    }
}
```

---

### 🔴 CRÍTICO: Info.plist es OBLIGATORIO para apps con UI y notificaciones

Sin Info.plist el bundle no es reconocido correctamente por macOS. Keys críticas:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" ...>
<plist version="1.0">
<dict>
    <!-- Sin esto aparece ícono en el Dock, lo cual NO queremos -->
    <key>LSUIElement</key>
    <true/>
    
    <!-- Sin esto las notificaciones no tienen permiso -->
    <key>NSUserNotificationsUsageDescription</key>
    <string>RemindMe necesita enviar notificaciones de recordatorio.</string>
    
    <!-- Bundle ID consistente — usar en SMAppService también -->
    <key>CFBundleIdentifier</key>
    <string>com.tuapp.remindme</string>
    
    <key>CFBundleName</key>
    <string>RemindMe</string>
    
    <key>CFBundleVersion</key>
    <string>1</string>
    
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    
    <!-- arm64 nativo en M1 -->
    <key>LSArchitecturePriority</key>
    <array><string>arm64</string></array>
    
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
</dict>
</plist>
```

---

### 🔴 CRÍTICO: UNUserNotificationCenter requiere delegate ANTES de pedir permisos

```swift
// ❌ MAL — pedir auth sin delegate causa que las notifs se pierdan cuando la app está activa
UNUserNotificationCenter.current().requestAuthorization(...)

// ✅ BIEN — siempre setear delegate primero
UNUserNotificationCenter.current().delegate = self
UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ... }
```

El delegate también es necesario para que las notificaciones aparezcan **cuando la app está en foreground** (menu bar apps siempre están en foreground desde perspectiva del sistema):

```swift
// Implementar en AppDelegate o NotificationManager
func userNotificationCenter(_ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
    // Sin esto, las notificaciones NO aparecen cuando la app está activa
    completionHandler([.banner, .sound])
}
```

---

### 🟡 Swift 6 concurrency: UNUserNotificationCenterDelegate

En Swift 6, el compilador se queja de `nonisolated` en métodos del delegate. Solución:

```swift
// ✅ Marcar el delegate como @MainActor
@MainActor
class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner])
    }
}
```

---

### 🟡 Timer no funciona en background threads

```swift
// ❌ MAL — Timer creado fuera del main thread no dispara
DispatchQueue.global().async {
    self.timer = Timer.scheduledTimer(...)
}

// ✅ BIEN — siempre en main thread o usar RunLoop explícito
DispatchQueue.main.async {
    self.timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
        self.scheduleNotification()
    }
}
```

---

### 🟡 "Start on Login" — usar SMAppService (macOS 13+), NO SMLoginItemSetEnabled

`SMLoginItemSetEnabled` requiere un helper app embebida (muy complejo). La API moderna:

```swift
import ServiceManagement

// ✅ API moderna macOS 13+
func setLaunchAtLogin(_ enabled: Bool) {
    do {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    } catch {
        print("Launch at login error: \(error)")
    }
}

// Verificar estado actual
var isRegistered: Bool {
    SMAppService.mainApp.status == .enabled
}
```

**Importante:** `SMAppService.mainApp` solo funciona si el app es un bundle `.app` correctamente firmado o al menos con Info.plist válido. No funciona con `swift run` directamente.

---

### 🟡 UserDefaults — usar suite compartida si quieres compartir entre targets

```swift
// Para app standalone sin extension, UserDefaults.standard está bien
// Si en el futuro agregas widget o extension, usar:
let defaults = UserDefaults(suiteName: "com.tuapp.remindme.shared")!
```

---

### 🟠 macOS Ventura+: Notificaciones requieren que el usuario las apruebe en System Settings

Después de `requestAuthorization`, el usuario debe ir a **System Settings → Notifications → RemindMe** y habilitarlas. La app NO puede forzar esto. Mostrar un mensaje de onboarding que guíe al usuario.

---

### 🟠 NSPopover vs NSWindow para el settings panel

- `NSPopover` es más fácil pero tiene quirks (se cierra al hacer click fuera)
- Para settings persistentes, mejor usar `NSWindow` standard

```swift
// ✅ Settings en NSWindow separado (no popover)
func openSettings() {
    if settingsWindow == nil {
        let view = SettingsView()
        settingsWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 500),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        settingsWindow?.contentView = NSHostingView(rootView: view)
        settingsWindow?.title = "Ajustes"
        settingsWindow?.isReleasedWhenClosed = false  // ⚠️ sin esto crashea al reabrir
    }
    settingsWindow?.center()
    settingsWindow?.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
}
```

**⚠️ `isReleasedWhenClosed = false` es CRÍTICO** — sin esto, cerrar la ventana la desaloca y al intentar reabrirla crashea.

---

### 🟠 SPM no genera .app bundle automáticamente

`swift build` genera un ejecutable plano, no un `.app`. Para que funcionen notificaciones, LaunchAgent, y el ícono del menu bar correctamente, necesitas crear el bundle manualmente con `build.sh`.

---

### 🟠 Múltiples notificaciones pendientes pueden acumularse

Si la app se reinicia sin limpiar las notificaciones pendientes, se acumulan:

```swift
// Siempre limpiar al iniciar y al reschedular
func reschedule(intervalMinutes: Int) {
    UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    // luego agregar las nuevas
}
```

---

### 🟢 Buenas prácticas

- Usar `@AppStorage` para persistencia simple de settings en SwiftUI views
- El ícono del status bar debe ser una imagen en template mode (blanco/negro adaptativo):
  ```swift
  let image = NSImage(systemSymbolName: "bell.fill", accessibilityDescription: "RemindMe")
  image?.isTemplate = true  // ← se adapta a dark/light menu bar
  statusItem.button?.image = image
  ```
- Agregar siempre un "Quit" en el menú del status bar (no hay otra forma de cerrar la app)
- Para el auto-close de notificaciones: usar `UNTimeIntervalNotificationTrigger` y NO manipular la notificación mostrada (no hay API pública para dismissearla programáticamente en macOS)

---

## Flujo de notificaciones (cómo funciona)

```
[App inicia]
    → requestAuthorization (pide permiso al usuario)
    → Si granted: iniciar ReminderTimer
    
[ReminderTimer tick cada X minutos]
    → NotificationManager.schedule()
    → UNUserNotificationCenter.add(request)
    → macOS muestra banner
    → Si autoClose: la notificación desaparece sola (macOS la maneja)
    
[Usuario cambia settings]
    → SettingsManager.save() → UserDefaults
    → ReminderTimer.reschedule(nuevo intervalo)
    → UNUserNotificationCenter.removeAllPending + re-schedule
```

---

## Build script (build.sh)

```bash
#!/bin/bash
# Crea un .app bundle válido para macOS
APP_NAME="RemindMe"
BUNDLE="$APP_NAME.app"

swift build -c release --arch arm64

mkdir -p "$BUNDLE/Contents/MacOS"
mkdir -p "$BUNDLE/Contents/Resources"

cp ".build/arm64-apple-macosx/release/$APP_NAME" "$BUNDLE/Contents/MacOS/"
cp "Info.plist" "$BUNDLE/Contents/"

# Si tienes icono:
# cp "Resources/AppIcon.icns" "$BUNDLE/Contents/Resources/"

echo "✅ Bundle creado: $BUNDLE"
echo "Para correr: open $BUNDLE"
```

---

## Checklist antes de cada feature nueva

- [ ] ¿El objeto vive lo suficiente? (no es variable local que se dealoca)
- [ ] ¿El delegate de UNUserNotificationCenter está seteado antes de pedir permisos?
- [ ] ¿El Timer está en el main thread?
- [ ] ¿Limpio notificaciones pendientes antes de re-schedulear?
- [ ] ¿La ventana tiene `isReleasedWhenClosed = false`?
- [ ] ¿El build.sh genera el .app bundle correctamente?
