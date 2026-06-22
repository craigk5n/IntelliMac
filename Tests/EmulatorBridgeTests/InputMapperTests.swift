import Testing
@testable import EmulatorBridge

@Suite("InputMapper Tests")
struct InputMapperTests {
    @Test("Arrow up maps to PD0L_J_N")
    func testArrowUpMapsToNorth() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_UpArrow) == "PD0L_J_N")
    }

    @Test("Arrow down maps to PD0L_J_S")
    func testArrowDownMapsToSouth() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_DownArrow) == "PD0L_J_S")
    }

    @Test("Arrow left maps to PD0L_J_W")
    func testArrowLeftMapsToWest() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_LeftArrow) == "PD0L_J_W")
    }

    @Test("Arrow right maps to PD0L_J_E")
    func testArrowRightMapsToEast() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_RightArrow) == "PD0L_J_E")
    }

    @Test("Number 1 maps to PD0L_KP1")
    func testKey1MapsToKeypad1() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_ANSI_1) == "PD0L_KP1")
    }

    @Test("Number 0 maps to PD0L_KP0")
    func testKey0MapsToKeypad0() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_ANSI_0) == "PD0L_KP0")
    }

    @Test("Minus maps to PD0L_KPC (Clear)")
    func testMinusMapsToKeypadClear() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_ANSI_Minus) == "PD0L_KPC")
    }

    @Test("Equal maps to PD0L_KPE (Enter)")
    func testEqualMapsToKeypadEnter() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_ANSI_Equal) == "PD0L_KPE")
    }

    @Test("Left Shift maps to PD0L_A_T (Top action)")
    func testShiftMapsToActionTop() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_Shift) == "PD0L_A_T")
    }

    @Test("Left Control maps to PD0L_A_L (Lower-left action)")
    func testControlMapsToActionLeft() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_Control) == "PD0L_A_L")
    }

    @Test("Left Option maps to PD0L_A_R (Lower-right action)")
    func testOptionMapsToActionRight() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_Option) == "PD0L_A_R")
    }

    @Test("W maps to PD0R_J_N (Player 2 North)")
    func testWMapsToP2North() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: InputMapper.kVK_ANSI_W) == "PD0R_J_N")
    }

    @Test("Unknown key returns nil")
    func testUnknownKeyReturnsNil() {
        let mapper = InputMapper()
        #expect(mapper.eventName(for: 0xFF) == nil)
    }

    @Test("Custom mapping overrides default")
    func testCustomMapping() {
        let mapper = InputMapper()
        mapper.setMapping(keyCode: InputMapper.kVK_UpArrow, event: "PD0R_J_S")
        #expect(mapper.eventName(for: InputMapper.kVK_UpArrow) == "PD0R_J_S")
    }

    @Test("Reset restores default mappings")
    func testResetToDefaults() {
        let mapper = InputMapper()
        mapper.setMapping(keyCode: InputMapper.kVK_UpArrow, event: "PD0R_J_S")
        mapper.resetToDefaults()
        #expect(mapper.eventName(for: InputMapper.kVK_UpArrow) == "PD0L_J_N")
    }

    @Test("All P1 keypad buttons are mapped")
    func testAllP1KeypadMapped() {
        let mapper = InputMapper()
        let keypadKeys: [UInt16] = [
            InputMapper.kVK_ANSI_1, InputMapper.kVK_ANSI_2, InputMapper.kVK_ANSI_3,
            InputMapper.kVK_ANSI_4, InputMapper.kVK_ANSI_5, InputMapper.kVK_ANSI_6,
            InputMapper.kVK_ANSI_7, InputMapper.kVK_ANSI_8, InputMapper.kVK_ANSI_9,
            InputMapper.kVK_ANSI_0, InputMapper.kVK_ANSI_Minus, InputMapper.kVK_ANSI_Equal,
        ]
        for key in keypadKeys {
            let event = mapper.eventName(for: key)
            #expect(event != nil, "Key \(key) should be mapped")
            #expect(event!.hasPrefix("PD0L_KP"), "Key \(key) should map to keypad")
        }
    }
}
