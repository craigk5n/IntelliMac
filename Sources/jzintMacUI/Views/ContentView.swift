import SwiftUI
import EmulatorBridge

struct ContentView: View {
    @Bindable var viewModel: EmulatorViewModel
    @Bindable var controllerVM: ControllerViewModel
    @Bindable var romBrowserVM: ROMBrowserViewModel
    @State private var showBrowser = true

    var body: some View {
        HStack(spacing: 0) {
            // ROM browser sidebar
            if showBrowser {
                ROMBrowserView(viewModel: romBrowserVM)
                    .frame(width: 200)
                Divider()
            }
            // Game display or welcome screen
            ZStack {
                EmulatorDisplayView(frameBuffer: viewModel.bridge.frameBuffer)
                    .aspectRatio(4.0/3.0, contentMode: .fit)
                    .background(Color.black)
                    .frame(minWidth: 320, minHeight: 240)

                if viewModel.emulatorState == .idle {
                    // Welcome overlay when no ROM is loaded
                    VStack(spacing: 16) {
                        Image(systemName: "gamecontroller")
                            .font(.system(size: 48))
                            .foregroundColor(.gray)

                        Text("jzintMacUI")
                            .font(.title2)
                            .foregroundColor(.gray)

                        Button("Open ROM...") {
                            viewModel.openROM()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                        Text("or drag & drop a ROM file")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            // Controller panel(s)
            if controllerVM.showController {
                HStack(spacing: 4) {
                    controllerView(for: controllerVM.controller1)

                    if controllerVM.controllerCount >= 2 {
                        controllerView(for: controllerVM.controller2)
                    }
                }
                .padding(4)
                .background(Color(nsColor: .windowBackgroundColor))
            }
        }
        .frame(minWidth: 480, minHeight: 380)
        .onChange(of: romBrowserVM.playingROM) { _, newROM in
            if newROM != nil {
                showBrowser = false
            }
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    showBrowser.toggle()
                } label: {
                    Image(systemName: "sidebar.left")
                }
                .help("Toggle ROM Browser")

                Button {
                    viewModel.openROM()
                } label: {
                    Image(systemName: "folder")
                }
                .help("Open ROM File")

                Button {
                    controllerVM.showController.toggle()
                } label: {
                    Image(systemName: controllerVM.showController
                          ? "gamecontroller.fill" : "gamecontroller")
                }
                .help("Toggle Controller Panel")

                Picker("Controllers", selection: $controllerVM.controllerCount) {
                    Text("1P").tag(1)
                    Text("2P").tag(2)
                }
                .pickerStyle(.segmented)
                .frame(width: 80)
                .help("Number of Controllers")
            }
        }
        .navigationTitle(viewModel.statusMessage)
        .background(KeyEventHandlingView(viewModel: viewModel, controllerVM: controllerVM))
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers: providers)
        }
        .onChange(of: viewModel.currentROMPath) { _, newPath in
            controllerVM.currentROMPath = newPath
        }
    }

    private func controllerView(for state: ControllerState) -> some View {
        ControllerView(
            state: state,
            onKeypadPress: { controllerVM.keypadPressed($0, player: state.player) },
            onKeypadRelease: { controllerVM.keypadReleased($0, player: state.player) },
            onActionPress: { controllerVM.actionPressed($0, player: state.player) },
            onActionRelease: { controllerVM.actionReleased($0, player: state.player) },
            onDiscChange: { controllerVM.discChanged($0, player: state.player) },
            onOverlayChanged: { image, url in
                controllerVM.setOverlay(image: image, url: url, for: state.player)
            }
        )
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
            let ext = url.pathExtension.lowercased()
            guard ["rom", "bin", "int", "itv"].contains(ext) else { return }
            DispatchQueue.main.async {
                viewModel.loadROM(at: url.path)
            }
        }
        return true
    }
}

/// Captures raw keyboard events via NSView and forwards to view models.
struct KeyEventHandlingView: NSViewRepresentable {
    let viewModel: EmulatorViewModel
    let controllerVM: ControllerViewModel

    func makeNSView(context: Context) -> KeyCaptureNSView {
        let view = KeyCaptureNSView()
        view.viewModel = viewModel
        view.controllerVM = controllerVM
        return view
    }

    func updateNSView(_ nsView: KeyCaptureNSView, context: Context) {
        nsView.viewModel = viewModel
        nsView.controllerVM = controllerVM
    }
}

class KeyCaptureNSView: NSView {
    var viewModel: EmulatorViewModel?
    var controllerVM: ControllerViewModel?
    private var eventMonitor: Any?

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        DispatchQueue.main.async { [weak self] in
            self?.window?.makeFirstResponder(self)
        }
        installEventMonitor()
    }

    override func removeFromSuperview() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        super.removeFromSuperview()
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        super.mouseDown(with: event)
    }

    /// Install a local event monitor that catches ALL key events (including
    /// arrows and space) before macOS consumes them for navigation.
    private func installEventMonitor() {
        guard eventMonitor == nil else { return }
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) {
            [weak self] event in
            guard let self = self,
                  self.window?.isKeyWindow == true else { return event }

            // Let events through to text fields, search bars, etc.
            if let firstResponder = self.window?.firstResponder,
               firstResponder is NSTextView || firstResponder is NSTextField {
                return event
            }

            switch event.type {
            case .keyDown:
                guard !event.isARepeat else { return nil }

                // Emulator hotkeys
                if event.keyCode == 0x35 { // Escape
                    self.viewModel?.togglePause()
                    return nil
                }

                // Let Cmd+key combinations through for menu shortcuts
                if event.modifierFlags.contains(.command) {
                    // Cmd+F = toggle fullscreen
                    if event.keyCode == 0x03 { // F key
                        self.window?.toggleFullScreen(nil)
                        return nil
                    }
                    return event // Let other Cmd combos through (Cmd+O, Cmd+R, etc.)
                }

                self.viewModel?.handleKeyDown(keyCode: event.keyCode)
                self.controllerVM?.reflectKeyDown(event.keyCode)
                return nil // Consume the event

            case .keyUp:
                self.viewModel?.handleKeyUp(keyCode: event.keyCode)
                self.controllerVM?.reflectKeyUp(event.keyCode)
                return nil

            case .flagsChanged:
                self.handleFlags(event)
                return nil

            default:
                return event
            }
        }
    }

    private func handleFlags(_ event: NSEvent) {
        let modifiers: [(NSEvent.ModifierFlags, UInt16)] = [
            (.shift,   0x38),
            (.control, 0x3B),
            (.option,  0x3A),
        ]
        for (flag, keyCode) in modifiers {
            if event.modifierFlags.contains(flag) {
                viewModel?.handleKeyDown(keyCode: keyCode)
                controllerVM?.reflectKeyDown(keyCode)
            } else {
                viewModel?.handleKeyUp(keyCode: keyCode)
                controllerVM?.reflectKeyUp(keyCode)
            }
        }
    }

    // These are still needed as fallbacks but the monitor handles most input
    override func keyDown(with event: NSEvent) {}
    override func keyUp(with event: NSEvent) {}
    override func flagsChanged(with event: NSEvent) {}
}
