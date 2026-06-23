import SwiftUI

/// Displays the 12-button numeric keypad (4x3 grid).
struct KeypadView: View {
    let state: ControllerState
    let onPress: (KeypadButton) -> Void
    let onRelease: (KeypadButton) -> Void

    var body: some View {
        VStack(spacing: 2) {
            ForEach(KeypadButton.grid, id: \.self) { row in
                HStack(spacing: 2) {
                    ForEach(row, id: \.self) { button in
                        KeypadButtonView(
                            button: button,
                            isPressed: state.pressedKeypad.contains(button),
                            onPress: { onPress(button) },
                            onRelease: { onRelease(button) }
                        )
                    }
                }
            }
        }
    }
}

/// A single keypad button with press/release handling.
struct KeypadButtonView: View {
    let button: KeypadButton
    let isPressed: Bool
    let onPress: () -> Void
    let onRelease: () -> Void

    var body: some View {
        Text(button.label)
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .frame(width: 40, height: 32)
            .background(isPressed ? Color.accentColor : Color(nsColor: .controlBackgroundColor))
            .foregroundColor(isPressed ? .white : .primary)
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.gray.opacity(0.5), lineWidth: 1)
            )
            .onMouseDown { onPress() }
            .onMouseUp { onRelease() }
    }
}

// MARK: - Mouse press/release modifiers

/// Detects mouse-down events on a view.
struct MouseDownModifier: ViewModifier {
    let action: () -> Void

    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in action() }
        )
    }
}

/// Detects mouse-up events on a view.
struct MouseUpModifier: ViewModifier {
    let action: () -> Void

    func body(content: Content) -> some View {
        content.onLongPressGesture(minimumDuration: .infinity, pressing: { pressing in
            if !pressing { action() }
        }, perform: {})
    }
}

extension View {
    func onMouseDown(perform action: @escaping () -> Void) -> some View {
        modifier(MouseDownModifier(action: action))
    }

    func onMouseUp(perform action: @escaping () -> Void) -> some View {
        modifier(MouseUpModifier(action: action))
    }
}
