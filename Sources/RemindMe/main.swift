import Cocoa

// MARK: - Entry Point
// ⚠️ No usar @main en ejecutables SPM — main.swift ES el entry point
// Swift 6: main.swift no tiene actor context implícito, hay que declararlo
MainActor.assumeIsolated {
    let delegate = AppDelegate()
    NSApplication.shared.delegate = delegate

    // Sin esto la app aparece en el Dock (redundante con LSUIElement en Info.plist,
    // pero necesario cuando se corre con `swift run` sin bundle)
    NSApp.setActivationPolicy(.accessory)
}

NSApp.run()
