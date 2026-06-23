import SwiftUI

/// Complete virtual Intellivision controller.
///
/// Layout from top to bottom: disc pad, keypad, action buttons.
/// Matches the physical controller layout.
struct ControllerView: View {
    let state: ControllerState
    let onKeypadPress: (KeypadButton) -> Void
    let onKeypadRelease: (KeypadButton) -> Void
    let onActionPress: (ActionButton) -> Void
    let onActionRelease: (ActionButton) -> Void
    let onDiscChange: (DiscDirection?) -> Void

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

            // Numeric keypad
            KeypadView(
                state: state,
                onPress: onKeypadPress,
                onRelease: onKeypadRelease
            )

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
    }
}
