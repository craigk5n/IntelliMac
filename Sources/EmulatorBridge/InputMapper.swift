import Foundation

/// Protocol for mapping keyboard input to jzIntv events.
public protocol InputMapperProtocol {
    func eventName(for keyCode: UInt16) -> String?
    func setMapping(keyCode: UInt16, event: String)
    func resetToDefaults()
    var currentMappings: [UInt16: String] { get }
}

/// Maps macOS key codes to jzIntv controller event names.
///
/// Default mappings follow the PRD specification:
/// - Arrow keys → disc directions
/// - Number row → keypad buttons
/// - Modifier keys → action buttons
public final class InputMapper: InputMapperProtocol {
    public private(set) var currentMappings: [UInt16: String]

    public init() {
        currentMappings = Self.defaultMappings
    }

    public func eventName(for keyCode: UInt16) -> String? {
        currentMappings[keyCode]
    }

    public func setMapping(keyCode: UInt16, event: String) {
        currentMappings[keyCode] = event
    }

    public func resetToDefaults() {
        currentMappings = Self.defaultMappings
    }

    // MARK: - macOS Virtual Key Codes

    // Arrow keys
    static let kVK_UpArrow: UInt16    = 0x7E
    static let kVK_DownArrow: UInt16  = 0x7D
    static let kVK_LeftArrow: UInt16  = 0x7B
    static let kVK_RightArrow: UInt16 = 0x7C

    // Number row (above letters)
    static let kVK_ANSI_1: UInt16 = 0x12
    static let kVK_ANSI_2: UInt16 = 0x13
    static let kVK_ANSI_3: UInt16 = 0x14
    static let kVK_ANSI_4: UInt16 = 0x15
    static let kVK_ANSI_5: UInt16 = 0x17
    static let kVK_ANSI_6: UInt16 = 0x16
    static let kVK_ANSI_7: UInt16 = 0x1A
    static let kVK_ANSI_8: UInt16 = 0x1C
    static let kVK_ANSI_9: UInt16 = 0x19
    static let kVK_ANSI_0: UInt16 = 0x1D
    static let kVK_ANSI_Minus: UInt16 = 0x1B
    static let kVK_ANSI_Equal: UInt16 = 0x18

    // Modifier keys
    static let kVK_Shift: UInt16   = 0x38
    static let kVK_Control: UInt16 = 0x3B
    static let kVK_Option: UInt16  = 0x3A

    // Right modifiers
    static let kVK_RightShift: UInt16   = 0x3C
    static let kVK_RightControl: UInt16 = 0x3E
    static let kVK_RightOption: UInt16  = 0x3D

    // Common keys
    static let kVK_Escape: UInt16 = 0x35
    static let kVK_Space: UInt16  = 0x31

    // WASD for Player 2
    static let kVK_ANSI_W: UInt16 = 0x0D
    static let kVK_ANSI_A: UInt16 = 0x00
    static let kVK_ANSI_S: UInt16 = 0x01
    static let kVK_ANSI_D: UInt16 = 0x02

    // Numpad for Player 2
    static let kVK_ANSI_Keypad1: UInt16 = 0x53
    static let kVK_ANSI_Keypad2: UInt16 = 0x54
    static let kVK_ANSI_Keypad3: UInt16 = 0x55
    static let kVK_ANSI_Keypad4: UInt16 = 0x56
    static let kVK_ANSI_Keypad5: UInt16 = 0x57
    static let kVK_ANSI_Keypad6: UInt16 = 0x58
    static let kVK_ANSI_Keypad7: UInt16 = 0x59
    static let kVK_ANSI_Keypad8: UInt16 = 0x5B
    static let kVK_ANSI_Keypad9: UInt16 = 0x5C
    static let kVK_ANSI_Keypad0: UInt16 = 0x52
    static let kVK_ANSI_KeypadMinus: UInt16 = 0x4E
    static let kVK_ANSI_KeypadEnter: UInt16 = 0x4C

    /// Default Player 1 keyboard mapping per PRD.
    static let defaultMappings: [UInt16: String] = [
        // Disc directions (P1)
        kVK_UpArrow:     "PD0L_D_N",
        kVK_DownArrow:   "PD0L_D_S",
        kVK_LeftArrow:   "PD0L_D_W",
        kVK_RightArrow:  "PD0L_D_E",

        // Keypad (P1)
        kVK_ANSI_1:      "PD0L_KP1",
        kVK_ANSI_2:      "PD0L_KP2",
        kVK_ANSI_3:      "PD0L_KP3",
        kVK_ANSI_4:      "PD0L_KP4",
        kVK_ANSI_5:      "PD0L_KP5",
        kVK_ANSI_6:      "PD0L_KP6",
        kVK_ANSI_7:      "PD0L_KP7",
        kVK_ANSI_8:      "PD0L_KP8",
        kVK_ANSI_9:      "PD0L_KP9",
        kVK_ANSI_0:      "PD0L_KP0",
        kVK_ANSI_Minus:  "PD0L_KPC",   // Clear
        kVK_ANSI_Equal:  "PD0L_KPE",   // Enter

        // Action buttons (P1)
        kVK_Space:       "PD0L_A_T",   // Top (fire) — most intuitive key
        kVK_Shift:       "PD0L_A_T",   // Top (alternate)
        kVK_Control:     "PD0L_A_L",   // Lower-Left
        kVK_Option:      "PD0L_A_R",   // Lower-Right

        // Disc directions (P2)
        kVK_ANSI_W:      "PD0R_D_N",
        kVK_ANSI_S:      "PD0R_D_S",
        kVK_ANSI_A:      "PD0R_D_W",
        kVK_ANSI_D:      "PD0R_D_E",

        // Keypad (P2)
        kVK_ANSI_Keypad1: "PD0R_KP1",
        kVK_ANSI_Keypad2: "PD0R_KP2",
        kVK_ANSI_Keypad3: "PD0R_KP3",
        kVK_ANSI_Keypad4: "PD0R_KP4",
        kVK_ANSI_Keypad5: "PD0R_KP5",
        kVK_ANSI_Keypad6: "PD0R_KP6",
        kVK_ANSI_Keypad7: "PD0R_KP7",
        kVK_ANSI_Keypad8: "PD0R_KP8",
        kVK_ANSI_Keypad9: "PD0R_KP9",
        kVK_ANSI_Keypad0: "PD0R_KP0",
        kVK_ANSI_KeypadMinus: "PD0R_KPC",
        kVK_ANSI_KeypadEnter: "PD0R_KPE",

        // Action buttons (P2)
        kVK_RightShift:   "PD0R_A_T",
        kVK_RightControl: "PD0R_A_L",
        kVK_RightOption:  "PD0R_A_R",
    ]
}
