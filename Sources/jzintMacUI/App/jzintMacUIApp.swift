import SwiftUI
import EmulatorBridge

@main
struct jzintMacUIApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .commands {
            // File menu
            CommandGroup(after: .newItem) {
                Button("Open ROM...") {
                    // Handled by ContentView's viewModel
                    NSApp.sendAction(#selector(AppCommands.openROM), to: nil, from: nil)
                }
                .keyboardShortcut("o")
            }

            // Emulation menu
            CommandMenu("Emulation") {
                Button("Pause / Resume") {
                    NSApp.sendAction(#selector(AppCommands.togglePause), to: nil, from: nil)
                }
                .keyboardShortcut(.escape, modifiers: [])

                Button("Reset") {
                    NSApp.sendAction(#selector(AppCommands.resetEmulator), to: nil, from: nil)
                }
                .keyboardShortcut("r")

                Divider()

                Button("Stop") {
                    NSApp.sendAction(#selector(AppCommands.stopEmulator), to: nil, from: nil)
                }
            }
        }
    }
}

/// Selectors for menu commands routed through responder chain.
@objc protocol AppCommands {
    func openROM()
    func togglePause()
    func resetEmulator()
    func stopEmulator()
}
