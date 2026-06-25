import Testing
@testable import IntelliMac
@testable import EmulatorBridge

@Suite("ControllerViewModel Tests")
struct ControllerViewModelTests {
    private func makeViewModel() -> ControllerViewModel {
        let bridge = EmulatorBridge()
        let mapper = InputMapper()
        return ControllerViewModel(bridge: bridge, inputMapper: mapper)
    }

    @Test("Initial state shows 1 controller visible")
    func testInitialState() {
        let vm = makeViewModel()
        #expect(vm.showController == true)
        #expect(vm.controllerCount == 1)
    }

    @Test("Keypad press updates state and sends event")
    func testKeypadPress() {
        let vm = makeViewModel()
        vm.keypadPressed(.five, player: .one)
        #expect(vm.controller1.pressedKeypad.contains(.five))
    }

    @Test("Keypad release clears state")
    func testKeypadRelease() {
        let vm = makeViewModel()
        vm.keypadPressed(.five, player: .one)
        vm.keypadReleased(.five, player: .one)
        #expect(!vm.controller1.pressedKeypad.contains(.five))
    }

    @Test("Action button press updates state")
    func testActionPress() {
        let vm = makeViewModel()
        vm.actionPressed(.top, player: .one)
        #expect(vm.controller1.pressedActions.contains(.top))
    }

    @Test("Action button release clears state")
    func testActionRelease() {
        let vm = makeViewModel()
        vm.actionPressed(.top, player: .one)
        vm.actionReleased(.top, player: .one)
        #expect(!vm.controller1.pressedActions.contains(.top))
    }

    @Test("Disc direction change updates state")
    func testDiscChange() {
        let vm = makeViewModel()
        vm.discChanged(.n, player: .one)
        #expect(vm.controller1.discDirection == .n)
    }

    @Test("Disc release (nil) clears direction")
    func testDiscRelease() {
        let vm = makeViewModel()
        vm.discChanged(.n, player: .one)
        vm.discChanged(nil, player: .one)
        #expect(vm.controller1.discDirection == nil)
    }

    @Test("Player 2 controller is independent")
    func testPlayer2Independent() {
        let vm = makeViewModel()
        vm.keypadPressed(.one, player: .one)
        vm.keypadPressed(.two, player: .two)
        #expect(vm.controller1.pressedKeypad.contains(.one))
        #expect(!vm.controller1.pressedKeypad.contains(.two))
        #expect(vm.controller2.pressedKeypad.contains(.two))
        #expect(!vm.controller2.pressedKeypad.contains(.one))
    }

    @Test("Keyboard reflection updates P1 keypad")
    func testKeyboardReflection() {
        let vm = makeViewModel()
        // Key code 0x12 = '1' key → PD0L_KP1
        vm.reflectKeyDown(0x12)
        #expect(vm.controller1.pressedKeypad.contains(.one))
        vm.reflectKeyUp(0x12)
        #expect(!vm.controller1.pressedKeypad.contains(.one))
    }

    @Test("Keyboard reflection updates P1 action buttons")
    func testKeyboardReflectionAction() {
        let vm = makeViewModel()
        // Key code 0x38 = Left Shift → PD0L_A_T
        vm.reflectKeyDown(0x38)
        #expect(vm.controller1.pressedActions.contains(.top))
    }

    @Test("Keyboard reflection updates P1 disc")
    func testKeyboardReflectionDisc() {
        let vm = makeViewModel()
        // Key code 0x7E = Up Arrow → PD0L_J_N
        vm.reflectKeyDown(0x7E)
        #expect(vm.controller1.discDirection == .n)
        vm.reflectKeyUp(0x7E)
        #expect(vm.controller1.discDirection == nil)
    }

    @Test("Keyboard reflection updates P2 via WASD")
    func testKeyboardReflectionP2() {
        let vm = makeViewModel()
        // Key code 0x0D = 'W' → PD0R_J_N
        vm.reflectKeyDown(0x0D)
        #expect(vm.controller2.discDirection == .n)
    }

    @Test("Unknown key code is ignored")
    func testUnknownKeyIgnored() {
        let vm = makeViewModel()
        vm.reflectKeyDown(0xFF)
        #expect(vm.controller1.pressedKeypad.isEmpty)
        #expect(vm.controller1.pressedActions.isEmpty)
        #expect(vm.controller1.discDirection == nil)
    }
}
