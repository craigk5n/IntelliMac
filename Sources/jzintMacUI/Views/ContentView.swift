import SwiftUI
import EmulatorBridge

struct ContentView: View {
    @State private var viewModel = EmulatorViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Game display
            EmulatorDisplayView(frameBuffer: viewModel.bridge.frameBuffer)
                .aspectRatio(4.0/3.0, contentMode: .fit)
                .background(Color.black)

            // Status bar
            HStack {
                Text(viewModel.statusMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                if viewModel.emulatorState == .running {
                    Circle()
                        .fill(.green)
                        .frame(width: 8, height: 8)
                } else if viewModel.emulatorState == .paused {
                    Circle()
                        .fill(.yellow)
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
        .frame(minWidth: 480, minHeight: 380)
        .background(KeyEventHandlingView(viewModel: viewModel))
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers: providers)
        }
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

/// Captures raw keyboard events via NSView and forwards to the view model.
struct KeyEventHandlingView: NSViewRepresentable {
    let viewModel: EmulatorViewModel

    func makeNSView(context: Context) -> KeyCaptureNSView {
        let view = KeyCaptureNSView()
        view.viewModel = viewModel
        return view
    }

    func updateNSView(_ nsView: KeyCaptureNSView, context: Context) {
        nsView.viewModel = viewModel
    }
}

class KeyCaptureNSView: NSView {
    var viewModel: EmulatorViewModel?

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        guard !event.isARepeat else { return }

        // Emulator hotkeys
        if event.keyCode == 0x35 { // Escape
            viewModel?.togglePause()
            return
        }

        viewModel?.handleKeyDown(keyCode: event.keyCode)
    }

    override func keyUp(with event: NSEvent) {
        viewModel?.handleKeyUp(keyCode: event.keyCode)
    }

    override func flagsChanged(with event: NSEvent) {
        // Handle modifier keys (Shift, Control, Option)
        let modifiers: [(NSEvent.ModifierFlags, UInt16)] = [
            (.shift,   0x38), // Left Shift
            (.control, 0x3B), // Left Control
            (.option,  0x3A), // Left Option
        ]

        for (flag, keyCode) in modifiers {
            if event.modifierFlags.contains(flag) {
                viewModel?.handleKeyDown(keyCode: keyCode)
            } else {
                viewModel?.handleKeyUp(keyCode: keyCode)
            }
        }
    }
}
