import SwiftUI

/// Displays the three side action buttons.
///
/// Layout mirrors the physical Intellivision controller:
/// Top button spans the width, Lower-Left and Lower-Right side by side below.
struct ActionButtonsView: View {
    let state: ControllerState
    let onPress: (ActionButton) -> Void
    let onRelease: (ActionButton) -> Void

    var body: some View {
        VStack(spacing: 3) {
            // Top action button (wider)
            ActionButtonView(
                button: .top,
                isPressed: state.pressedActions.contains(.top),
                onPress: { onPress(.top) },
                onRelease: { onRelease(.top) }
            )
            .frame(width: 84)

            // Lower-Left and Lower-Right side by side
            HStack(spacing: 3) {
                ActionButtonView(
                    button: .lowerLeft,
                    isPressed: state.pressedActions.contains(.lowerLeft),
                    onPress: { onPress(.lowerLeft) },
                    onRelease: { onRelease(.lowerLeft) }
                )
                .frame(width: 40)

                ActionButtonView(
                    button: .lowerRight,
                    isPressed: state.pressedActions.contains(.lowerRight),
                    onPress: { onPress(.lowerRight) },
                    onRelease: { onRelease(.lowerRight) }
                )
                .frame(width: 40)
            }
        }
    }
}

/// A single action button with press/release handling.
struct ActionButtonView: View {
    let button: ActionButton
    let isPressed: Bool
    let onPress: () -> Void
    let onRelease: () -> Void

    var body: some View {
        Text(button.label)
            .font(.system(size: 12, weight: .semibold))
            .frame(maxWidth: .infinity)
            .frame(height: 28)
            .background(isPressed ? Color.accentColor : Color(nsColor: .controlBackgroundColor))
            .foregroundColor(isPressed ? .white : .primary)
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.gray.opacity(0.5), lineWidth: 1)
            )
            .onMouseDown { onPress() }
            .onMouseUp { onRelease() }
    }
}
