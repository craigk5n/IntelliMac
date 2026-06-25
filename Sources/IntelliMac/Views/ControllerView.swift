import SwiftUI
import UniformTypeIdentifiers

/// Complete virtual Intellivision controller.
///
/// Layout from top to bottom: disc pad, keypad, action buttons.
/// Accepts image drag-and-drop onto the keypad area to set the controller overlay.
/// Right-click for "Choose Overlay Image..." / "Clear Overlay".
struct ControllerView: View {
    let state: ControllerState
    let onKeypadPress: (KeypadButton) -> Void
    let onKeypadRelease: (KeypadButton) -> Void
    let onActionPress: (ActionButton) -> Void
    let onActionRelease: (ActionButton) -> Void
    let onDiscChange: (DiscDirection?) -> Void
    /// Called with (image, sourceURL) when overlay is set, or (nil, nil) when cleared.
    let onOverlayChanged: (NSImage?, URL?) -> Void

    @State private var isDroppingOverlay = false

    var body: some View {
        VStack(spacing: 12) {
            // Player label
            Text("Player \(state.player.rawValue)")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)

            // Directional disc
            DiscPadView(
                state: state,
                onDirectionChange: onDiscChange
            )

            // Keypad — accepts overlay images via drag-and-drop
            OverlayKeypadView(
                state: state,
                overlayImage: state.overlayImage,
                showKeyboardHints: false,
                inputMapper: nil,
                onPress: onKeypadPress,
                onRelease: onKeypadRelease
            )
            .overlay(
                // Drop-target highlight ring
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.accentColor, lineWidth: 2)
                    .opacity(isDroppingOverlay ? 1 : 0)
                    .animation(.easeInOut(duration: 0.15), value: isDroppingOverlay)
            )
            .onDrop(of: [.image, .fileURL], isTargeted: $isDroppingOverlay) { providers in
                handleOverlayDrop(providers: providers)
            }

            // Action buttons
            ActionButtonsView(
                state: state,
                onPress: onActionPress,
                onRelease: onActionRelease
            )
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(nsColor: .windowBackgroundColor))
                .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
        .contextMenu {
            Button("Choose Overlay Image…") {
                chooseOverlayImage()
            }
            if state.overlayImage != nil {
                Button("Clear Overlay") {
                    onOverlayChanged(nil, nil)
                }
            }
        }
    }

    // MARK: - Overlay helpers

    private func handleOverlayDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }

        // Try file URL first so we preserve the source path for persistence
        if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil),
                      let image = NSImage(contentsOf: url) else { return }
                DispatchQueue.main.async { onOverlayChanged(image, url) }
            }
            return true
        }

        // Fall back to raw image data (drags from image-editing apps — no file URL)
        if provider.canLoadObject(ofClass: NSImage.self) {
            _ = provider.loadObject(ofClass: NSImage.self) { image, _ in
                guard let nsImage = image as? NSImage else { return }
                DispatchQueue.main.async { onOverlayChanged(nsImage, nil) }
            }
            return true
        }

        return false
    }

    private func chooseOverlayImage() {
        let panel = NSOpenPanel()
        panel.title = "Choose Overlay Image"
        panel.message = "Select an image to display behind the Player \(state.player.rawValue) keypad"
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.begin { response in
            guard response == .OK, let url = panel.url,
                  let image = NSImage(contentsOf: url) else { return }
            onOverlayChanged(image, url)
        }
    }
}
