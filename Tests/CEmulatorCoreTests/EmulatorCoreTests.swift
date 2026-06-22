import Testing
@testable import CEmulatorCore

@Suite("CEmulatorCore Tests")
struct EmulatorCoreTests {
    @Test("Emulator core initializes successfully")
    func testInit() {
        let result = emu_init()
        #expect(result == 0)
    }
}
