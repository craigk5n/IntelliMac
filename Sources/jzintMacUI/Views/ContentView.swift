import SwiftUI
import EmulatorBridge

struct ContentView: View {
    @Bindable var viewModel: EmulatorViewModel
    @Bindable var controllerVM: ControllerViewModel

    var body: some View {
        HStack(spacing: 0) {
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
        .toolbar {
            ToolbarItemGroup {
                Button {
                    viewModel.openROM()
                } label: {
                    Image(systemName: "folder")
                }
                .help("Open ROM")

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
    }

    private func controllerView(for state: ControllerState) -> some View {
        ControllerView(
            state: state,
            onKeypadPress: { controllerVM.keypadPressed($0, player: state.player) },
            onKeypadRelease: { controllerVM.keypadReleased($0, player: state.player) },
            onActionPress: { controllerVM.actionPressed($0, player: state.player) },
            onActionRelease: { controllerVM.actionReleased($0, player: state.player) },
            onDiscChange: { controllerVM.discChanged($0, player: state.player) }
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

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        // Become first responder when added to window
        DispatchQueue.main.async { [weak self] in
            self?.window?.makeFirstResponder(self)
        }
    }

    override func mouseDown(with event: NSEvent) {
        // Grab focus on click
        window?.makeFirstResponder(self)
        super.mouseDown(with: event)
    }

    override func keyDown(with event: NSEvent) {
        guard !event.isARepeat else { return }

        // Emulator hotkeys
        if event.keyCode == 0x35 { // Escape
            viewModel?.togglePause()
            return
        }

        viewModel?.handleKeyDown(keyCode: event.keyCode)
        controllerVM?.reflectKeyDown(event.keyCode)
        // Do NOT call super — prevents system "bonk" sound
    }

    override func keyUp(with event: NSEvent) {
        viewModel?.handleKeyUp(keyCode: event.keyCode)
        controllerVM?.reflectKeyUp(event.keyCode)
    }

    // Intercept arrow keys and space before the system consumes them
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        switch event.keyCode {
        case 0x7E, 0x7D, 0x7B, 0x7C, 0x31: // up, down, left, right, space
            if event.type == .keyDown {
                keyDown(with: event)
            }
            return true
        default:
            return super.performKeyEquivalent(with: event)
        }
    }

    override func flagsChanged(with event: NSEvent) {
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
}
