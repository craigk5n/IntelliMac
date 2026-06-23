import SwiftUI
import EmulatorBridge

/// Shared app state accessible from both menus and views.
@Observable
final class AppState {
    let bridge: EmulatorBridge
    let inputMapper: InputMapper
    let emulatorVM: EmulatorViewModel
    let controllerVM: ControllerViewModel

    init() {
        let bridge = EmulatorBridge()
        let mapper = InputMapper()
        self.bridge = bridge
        self.inputMapper = mapper
        self.emulatorVM = EmulatorViewModel(bridge: bridge, inputMapper: mapper)
        self.controllerVM = ControllerViewModel(bridge: bridge, inputMapper: mapper)
    }
}

@main
struct jzintMacUIApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: appState.emulatorVM, controllerVM: appState.controllerVM)
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Open ROM...") {
                    appState.emulatorVM.openROM()
                }
                .keyboardShortcut("o")
            }

            CommandMenu("Emulation") {
                Button(appState.emulatorVM.emulatorState == .paused ? "Resume" : "Pause") {
                    appState.emulatorVM.togglePause()
                }
                .disabled(appState.emulatorVM.emulatorState == .idle)

                Button("Reset") {
                    appState.emulatorVM.reset()
                }
                .keyboardShortcut("r")
                .disabled(appState.emulatorVM.emulatorState == .idle)

                Divider()

                Button("Stop") {
                    appState.emulatorVM.stop()
                }
                .disabled(appState.emulatorVM.emulatorState == .idle)
            }
        }
    }
}
