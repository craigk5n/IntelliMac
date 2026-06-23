import Testing
@testable import jzintMacUI

@Suite("ControllerState Tests")
struct ControllerStateTests {
    @Test("Player 1 event prefix is PD0L")
    func testPlayer1Prefix() {
        let state = ControllerState(player: .one)
        #expect(state.player.eventPrefix == "PD0L")
    }

    @Test("Player 2 event prefix is PD0R")
    func testPlayer2Prefix() {
        let state = ControllerState(player: .two)
        #expect(state.player.eventPrefix == "PD0R")
    }

    @Test("Keypad event names are correct for P1")
    func testKeypadEventNames() {
        let state = ControllerState(player: .one)
        #expect(state.eventName(for: .one) == "PD0L_KP1")
        #expect(state.eventName(for: .zero) == "PD0L_KP0")
        #expect(state.eventName(for: .clear) == "PD0L_KPC")
        #expect(state.eventName(for: .enter) == "PD0L_KPE")
    }

    @Test("Action event names are correct for P2")
    func testActionEventNames() {
        let state = ControllerState(player: .two)
        #expect(state.eventName(for: .top) == "PD0R_A_T")
        #expect(state.eventName(for: .lowerLeft) == "PD0R_A_L")
        #expect(state.eventName(for: .lowerRight) == "PD0R_A_R")
    }

    @Test("Disc event names are correct")
    func testDiscEventNames() {
        let state = ControllerState(player: .one)
        #expect(state.eventName(for: .n) == "PD0L_D_N")
        #expect(state.eventName(for: .se) == "PD0L_D_SE")
        #expect(state.eventName(for: .wnw) == "PD0L_D_WNW")
    }

    @Test("Keypad grid has 4 rows of 3 buttons")
    func testKeypadGrid() {
        #expect(KeypadButton.grid.count == 4)
        for row in KeypadButton.grid {
            #expect(row.count == 3)
        }
    }

    @Test("Keypad grid covers all 12 buttons")
    func testKeypadGridCompleteness() {
        let gridButtons = Set(KeypadButton.grid.flatMap { $0 })
        let allButtons = Set(KeypadButton.allCases)
        #expect(gridButtons == allButtons)
    }

    @Test("Disc direction from angle maps correctly")
    func testDiscFromAngle() {
        #expect(DiscDirection.from(angle: 0) == .n)
        #expect(DiscDirection.from(angle: 90) == .e)
        #expect(DiscDirection.from(angle: 180) == .s)
        #expect(DiscDirection.from(angle: 270) == .w)
        #expect(DiscDirection.from(angle: 45) == .ne)
        #expect(DiscDirection.from(angle: 22.5) == .nne)
    }

    @Test("Disc direction wraps at 360")
    func testDiscWraparound() {
        #expect(DiscDirection.from(angle: 360) == .n)
        #expect(DiscDirection.from(angle: -90) == .w)
    }

    @Test("Initial state has nothing pressed")
    func testInitialState() {
        let state = ControllerState(player: .one)
        #expect(state.pressedKeypad.isEmpty)
        #expect(state.pressedActions.isEmpty)
        #expect(state.discDirection == nil)
    }
}
