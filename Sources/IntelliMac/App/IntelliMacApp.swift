import SwiftUI
import EmulatorBridge

/// Activates the app as a foreground application on launch.
/// Required because `swift run` launches as a background process.
class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        // Make the first window key
        DispatchQueue.main.async {
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
        }
    }
}

/// Shared app state accessible from both menus and views.
@Observable
final class AppState {
    let bridge: EmulatorBridge
    let inputMapper: InputMapper
    let emulatorVM: EmulatorViewModel
    let controllerVM: ControllerViewModel
    let romBrowserVM: ROMBrowserViewModel

    init() {
        let bridge = EmulatorBridge()
        let mapper = InputMapper()
        self.bridge = bridge
        self.inputMapper = mapper
        let emuVM = EmulatorViewModel(bridge: bridge, inputMapper: mapper)
        self.emulatorVM = emuVM
        self.controllerVM = ControllerViewModel(bridge: bridge, inputMapper: mapper)
        self.romBrowserVM = ROMBrowserViewModel { path in
            emuVM.loadROM(at: path)
        }
    }
}

@main
struct IntelliMacApp: App {
    @State private var appState = AppState()
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: appState.emulatorVM,
                       controllerVM: appState.controllerVM,
                       romBrowserVM: appState.romBrowserVM)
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
