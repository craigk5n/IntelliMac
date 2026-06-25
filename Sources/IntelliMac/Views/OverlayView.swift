import SwiftUI
import EmulatorBridge

/// Displays a game-specific overlay image on the keypad.
/// Optionally shows keyboard hint labels on each button.
struct OverlayKeypadView: View {
    let state: ControllerState
    let overlayImage: NSImage?
    let showKeyboardHints: Bool
    let inputMapper: InputMapper?
    let onPress: (KeypadButton) -> Void
    let onRelease: (KeypadButton) -> Void

    // Keypad layout constants — kept in sync with OverlayKeypadButtonView's frame
    // and the grid's stacking so the overlay can match the grid exactly.
    fileprivate static let buttonWidth: CGFloat = 40
    fileprivate static let buttonHeight: CGFloat = 32
    fileprivate static let spacing: CGFloat = 2
    private static let columns = 3
    private static let rows = 4

    /// Exact size of the 4x3 keypad grid (buttons + inter-button spacing).
    private var gridSize: CGSize {
        CGSize(
            width: Self.buttonWidth * CGFloat(Self.columns) + Self.spacing * CGFloat(Self.columns - 1),
            height: Self.buttonHeight * CGFloat(Self.rows) + Self.spacing * CGFloat(Self.rows - 1)
        )
    }

    var body: some View {
        ZStack {
            // Overlay image behind buttons (if available). Fill the exact keypad
            // grid bounds and clip, so it covers the buttons regardless of the
            // image's native aspect ratio.
            if let image = overlayImage {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: gridSize.width, height: gridSize.height)
                    .clipped()
                    .opacity(0.85)
                    .allowsHitTesting(false)
            }

            // Keypad grid on top
            VStack(spacing: Self.spacing) {
                ForEach(KeypadButton.grid, id: \.self) { row in
                    HStack(spacing: Self.spacing) {
                        ForEach(row, id: \.self) { button in
                            OverlayKeypadButtonView(
                                button: button,
                                isPressed: state.pressedKeypad.contains(button),
                                keyHint: showKeyboardHints ? keyHint(for: button) : nil,
                                hasOverlay: overlayImage != nil,
                                onPress: { onPress(button) },
                                onRelease: { onRelease(button) }
                            )
                        }
                    }
                }
            }
        }
    }

    /// Find the keyboard key that maps to this keypad button.
    private func keyHint(for button: KeypadButton) -> String? {
        guard let mapper = inputMapper else { return nil }
        let targetEvent = state.eventName(for: button)
        for (keyCode, event) in mapper.currentMappings {
            if event == targetEvent {
                return keyLabel(for: keyCode)
            }
        }
        return nil
    }

    /// Human-readable label for a macOS key code.
    private func keyLabel(for keyCode: UInt16) -> String {
        let labels: [UInt16: String] = [
            0x12: "1", 0x13: "2", 0x14: "3", 0x15: "4", 0x17: "5",
            0x16: "6", 0x1A: "7", 0x1C: "8", 0x19: "9", 0x1D: "0",
            0x1B: "-", 0x18: "=",
            0x53: "N1", 0x54: "N2", 0x55: "N3", 0x56: "N4", 0x57: "N5",
            0x58: "N6", 0x59: "N7", 0x5B: "N8", 0x5C: "N9", 0x52: "N0",
            0x4E: "N-", 0x4C: "N↩",
        ]
        return labels[keyCode] ?? "?"
    }
}

/// Keypad button that can show overlay transparency and keyboard hints.
struct OverlayKeypadButtonView: View {
    let button: KeypadButton
    let isPressed: Bool
    let keyHint: String?
    let hasOverlay: Bool
    let onPress: () -> Void
    let onRelease: () -> Void

    var body: some View {
        VStack(spacing: 1) {
            Text(button.label)
                .font(.system(size: hasOverlay ? 11 : 14, weight: .bold, design: .rounded))

            if let hint = keyHint {
                Text(hint)
                    .font(.system(size: 8))
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: OverlayKeypadView.buttonWidth, height: OverlayKeypadView.buttonHeight)
        .background(
            isPressed
                ? Color.accentColor.opacity(0.8)
                : (hasOverlay ? Color.clear : Color(nsColor: .controlBackgroundColor).opacity(0.9))
        )
        .foregroundColor(isPressed ? .white : .primary)
        .cornerRadius(4)
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.gray.opacity(hasOverlay ? 0.3 : 0.5), lineWidth: 1)
        )
        .onMouseDown { onPress() }
        .onMouseUp { onRelease() }
    }
}
