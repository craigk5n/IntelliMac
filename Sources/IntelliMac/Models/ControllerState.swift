import Foundation
import AppKit

/// Represents which player this controller is for.
enum Player: Int, Sendable {
    case one = 1
    case two = 2

    /// jzIntv event prefix: "PD0L" for player 1, "PD0R" for player 2.
    var eventPrefix: String {
        self == .one ? "PD0L" : "PD0R"
    }
}

/// Intellivision keypad button identifiers.
enum KeypadButton: Int, CaseIterable, Sendable {
    case one = 1, two, three, four, five, six, seven, eight, nine
    case clear = 10  // "C" button
    case zero = 0
    case enter = 11  // "E" button

    /// Display label for the button.
    var label: String {
        switch self {
        case .one: "1"
        case .two: "2"
        case .three: "3"
        case .four: "4"
        case .five: "5"
        case .six: "6"
        case .seven: "7"
        case .eight: "8"
        case .nine: "9"
        case .clear: "C"
        case .zero: "0"
        case .enter: "E"
        }
    }

    /// jzIntv event suffix (e.g., "KP1", "KPC", "KPE").
    var eventSuffix: String {
        switch self {
        case .clear: "KPC"
        case .enter: "KPE"
        default: "KP\(rawValue)"
        }
    }

    /// Buttons in display order (4 rows x 3 columns).
    static let grid: [[KeypadButton]] = [
        [.one, .two, .three],
        [.four, .five, .six],
        [.seven, .eight, .nine],
        [.clear, .zero, .enter],
    ]
}

/// Intellivision action button identifiers.
enum ActionButton: String, CaseIterable, Sendable {
    case top = "A_T"
    case lowerLeft = "A_L"
    case lowerRight = "A_R"

    var label: String {
        switch self {
        case .top: "Top"
        case .lowerLeft: "L"
        case .lowerRight: "R"
        }
    }
}

/// 16-direction disc identifiers matching jzIntv cfg_event_action names.
/// Uses "D_" prefix (disc), not "J_" (joystick).
enum DiscDirection: String, CaseIterable, Sendable {
    case n = "D_N"
    case nne = "D_NNE"
    case ne = "D_NE"
    case ene = "D_ENE"
    case e = "D_E"
    case ese = "D_ESE"
    case se = "D_SE"
    case sse = "D_SSE"
    case s = "D_S"
    case ssw = "D_SSW"
    case sw = "D_SW"
    case wsw = "D_WSW"
    case w = "D_W"
    case wnw = "D_WNW"
    case nw = "D_NW"
    case nnw = "D_NNW"

    /// Angle in degrees (0 = East, counter-clockwise).
    var angle: Double {
        let index = DiscDirection.allCases.firstIndex(of: self)!
        return Double(index) * 22.5
    }

    /// Determine direction from an angle (in degrees, 0 = North, clockwise).
    static func from(angle degrees: Double) -> DiscDirection {
        // Normalize to 0-360
        var a = degrees.truncatingRemainder(dividingBy: 360)
        if a < 0 { a += 360 }
        // Each direction covers 22.5 degrees, centered on its angle
        // N=0°, NNE=22.5°, NE=45°, etc.
        let index = Int((a + 11.25).truncatingRemainder(dividingBy: 360) / 22.5)
        let ordered: [DiscDirection] = [.n, .nne, .ne, .ene, .e, .ese, .se, .sse,
                                         .s, .ssw, .sw, .wsw, .w, .wnw, .nw, .nnw]
        return ordered[index % 16]
    }
}

/// Observable state of a single Intellivision controller.
@Observable
final class ControllerState {
    let player: Player

    /// Currently pressed keypad buttons.
    var pressedKeypad: Set<KeypadButton> = []
    /// Currently pressed action buttons.
    var pressedActions: Set<ActionButton> = []
    /// Currently active disc direction (nil = centered).
    var discDirection: DiscDirection? = nil

    /// Game-specific overlay image displayed behind the keypad buttons.
    var overlayImage: NSImage? = nil

    init(player: Player) {
        self.player = player
    }

    func setOverlay(from url: URL) {
        overlayImage = NSImage(contentsOf: url)
    }

    func clearOverlay() {
        overlayImage = nil
    }

    /// Full jzIntv event name for a keypad button.
    func eventName(for button: KeypadButton) -> String {
        "\(player.eventPrefix)_\(button.eventSuffix)"
    }

    /// Full jzIntv event name for an action button.
    func eventName(for button: ActionButton) -> String {
        "\(player.eventPrefix)_\(button.rawValue)"
    }

    /// Full jzIntv event name for a disc direction.
    func eventName(for direction: DiscDirection) -> String {
        "\(player.eventPrefix)_\(direction.rawValue)"
    }
}
