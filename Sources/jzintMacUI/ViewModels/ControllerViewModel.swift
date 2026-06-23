import SwiftUI
import EmulatorBridge

/// Manages one or two virtual Intellivision controllers.
///
/// Translates UI interactions (mouse clicks, keyboard events) into
/// jzIntv event names and forwards them to the EmulatorBridge.
@Observable
final class ControllerViewModel {
    let controller1: ControllerState
    let controller2: ControllerState
    var showController = true
    var controllerCount = 1

    private let bridge: EmulatorBridge
    private let inputMapper: InputMapper

    /// Track previous disc direction per controller for release events.
    private var lastDisc1: DiscDirection? = nil
    private var lastDisc2: DiscDirection? = nil

    init(bridge: EmulatorBridge, inputMapper: InputMapper) {
        self.bridge = bridge
        self.inputMapper = inputMapper
        self.controller1 = ControllerState(player: .one)
        self.controller2 = ControllerState(player: .two)
    }

    // MARK: - Keypad

    func keypadPressed(_ button: KeypadButton, player: Player) {
        let state = controllerState(for: player)
        state.pressedKeypad.insert(button)
        bridge.sendInput(event: state.eventName(for: button), pressed: true)
    }

    func keypadReleased(_ button: KeypadButton, player: Player) {
        let state = controllerState(for: player)
        state.pressedKeypad.remove(button)
        bridge.sendInput(event: state.eventName(for: button), pressed: false)
    }

    // MARK: - Action Buttons

    func actionPressed(_ button: ActionButton, player: Player) {
        let state = controllerState(for: player)
        state.pressedActions.insert(button)
        bridge.sendInput(event: state.eventName(for: button), pressed: true)
    }

    func actionReleased(_ button: ActionButton, player: Player) {
        let state = controllerState(for: player)
        state.pressedActions.remove(button)
        bridge.sendInput(event: state.eventName(for: button), pressed: false)
    }

    // MARK: - Disc

    func discChanged(_ direction: DiscDirection?, player: Player) {
        let state = controllerState(for: player)
        let lastDisc = player == .one ? lastDisc1 : lastDisc2

        // Release previous direction
        if let prev = lastDisc {
            bridge.sendInput(event: state.eventName(for: prev), pressed: false)
        }

        // Press new direction
        if let dir = direction {
            bridge.sendInput(event: state.eventName(for: dir), pressed: true)
        }

        state.discDirection = direction
        if player == .one {
            lastDisc1 = direction
        } else {
            lastDisc2 = direction
        }
    }

    // MARK: - Keyboard Reflection

    /// Called when a keyboard key is pressed. Updates controller visual state
    /// to reflect the corresponding button.
    func reflectKeyDown(_ keyCode: UInt16) {
        guard let eventName = inputMapper.eventName(for: keyCode) else { return }
        reflectEvent(eventName, pressed: true)
    }

    /// Called when a keyboard key is released.
    func reflectKeyUp(_ keyCode: UInt16) {
        guard let eventName = inputMapper.eventName(for: keyCode) else { return }
        reflectEvent(eventName, pressed: false)
    }

    // MARK: - Private

    private func controllerState(for player: Player) -> ControllerState {
        player == .one ? controller1 : controller2
    }

    /// Parse a jzIntv event name and update the corresponding controller state.
    private func reflectEvent(_ eventName: String, pressed: Bool) {
        // Determine player from prefix
        let player: Player
        let suffix: String
        if eventName.hasPrefix("PD0L_") {
            player = .one
            suffix = String(eventName.dropFirst(5))
        } else if eventName.hasPrefix("PD0R_") {
            player = .two
            suffix = String(eventName.dropFirst(5))
        } else {
            return
        }

        let state = controllerState(for: player)

        // Match keypad buttons
        for button in KeypadButton.allCases {
            if suffix == button.eventSuffix {
                if pressed {
                    state.pressedKeypad.insert(button)
                } else {
                    state.pressedKeypad.remove(button)
                }
                return
            }
        }

        // Match action buttons
        for button in ActionButton.allCases {
            if suffix == button.rawValue {
                if pressed {
                    state.pressedActions.insert(button)
                } else {
                    state.pressedActions.remove(button)
                }
                return
            }
        }

        // Match disc directions
        for dir in DiscDirection.allCases {
            if suffix == dir.rawValue {
                if pressed {
                    state.discDirection = dir
                } else if state.discDirection == dir {
                    state.discDirection = nil
                }
                return
            }
        }
    }
}
