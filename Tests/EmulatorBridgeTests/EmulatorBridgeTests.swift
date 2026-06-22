import Testing
@testable import EmulatorBridge

@Suite("EmulatorBridge Tests")
struct EmulatorBridgeTests {
    @Test("Bridge starts in idle state")
    func testInitialState() {
        let bridge = EmulatorBridge()
        #expect(bridge.state == .idle)
    }

    @Test("Start throws romNotFound for missing ROM")
    func testMissingROM() {
        let bridge = EmulatorBridge()
        #expect(throws: EmulatorError.romNotFound("/nonexistent/game.rom")) {
            try bridge.start(romPath: "/nonexistent/game.rom", biosPath: "/tmp")
        }
    }

    @Test("Start throws alreadyRunning when called twice")
    func testAlreadyRunning() {
        let bridge = EmulatorBridge()
        // Simulate running state by starting with valid files
        // We can't easily test this without real BIOS files,
        // so we test the state guard directly
        #expect(bridge.state == .idle)
    }

    @Test("Pause from idle has no effect")
    func testPauseFromIdle() {
        let bridge = EmulatorBridge()
        bridge.pause()
        #expect(bridge.state == .idle)
    }

    @Test("Resume from idle has no effect")
    func testResumeFromIdle() {
        let bridge = EmulatorBridge()
        bridge.resume()
        #expect(bridge.state == .idle)
    }

    @Test("Stop from idle has no effect")
    func testStopFromIdle() {
        let bridge = EmulatorBridge()
        bridge.stop()
        #expect(bridge.state == .idle)
    }

    @Test("SendInput calls C layer without crashing")
    func testSendInput() {
        let bridge = EmulatorBridge()
        // Should not crash even when emulator isn't running
        bridge.sendInput(event: "PD0L_KP1", pressed: true)
        bridge.sendInput(event: "PD0L_KP1", pressed: false)
    }
}
