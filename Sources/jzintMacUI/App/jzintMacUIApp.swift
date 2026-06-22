import SwiftUI
import EmulatorBridge

@main
struct jzintMacUIApp: App {
    @State private var viewModel = EmulatorViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .commands {
            // File menu
            CommandGroup(after: .newItem) {
                Button("Open ROM...") {
                    viewModel.openROM()
                }
                .keyboardShortcut("o")
            }

            // Emulation menu
            CommandMenu("Emulation") {
                Button(viewModel.emulatorState == .paused ? "Resume" : "Pause") {
                    viewModel.togglePause()
                }
                .keyboardShortcut(.escape, modifiers: [])
                .disabled(viewModel.emulatorState == .idle)

                Button("Reset") {
                    viewModel.reset()
                }
                .keyboardShortcut("r")
                .disabled(viewModel.emulatorState == .idle)

                Divider()

                Button("Stop") {
                    viewModel.stop()
                }
                .disabled(viewModel.emulatorState == .idle)
            }
        }
    }
}
