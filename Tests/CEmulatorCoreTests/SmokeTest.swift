import Testing
import Foundation
@testable import CEmulatorCore

// Global state for C callbacks (C function pointers cannot capture closures)
private var g_frameReceived = false
private var g_frameWidth: Int32 = 0
private var g_frameHeight: Int32 = 0

@Suite("Smoke Tests")
struct SmokeTests {
    static let biosPath = "/Users/cknudsen/programs/jzintv-20200712-osx-sdl2/bin"
    static let romPath = "/Users/cknudsen/programs/Intellivision/Astrosmash (NA).int"

    @Test("BIOS files exist at expected path")
    func testBIOSExists() {
        let fm = FileManager.default
        #expect(fm.fileExists(atPath: "\(Self.biosPath)/exec.bin"), "exec.bin not found")
        #expect(fm.fileExists(atPath: "\(Self.biosPath)/grom.bin"), "grom.bin not found")
    }

    @Test("ROM file exists at expected path")
    func testROMExists() {
        let fm = FileManager.default
        #expect(fm.fileExists(atPath: Self.romPath), "Astrosmash ROM not found")
    }

    @Test("emu_init succeeds")
    func testEmuInit() {
        #expect(emu_init() == 0)
    }

    @Test("Input injection without running emulator does not crash")
    func testInputInjectionSafe() {
        emu_inject_input("PD0L_KP1", 1)
        emu_inject_input("PD0L_KP1", 0)
        #expect(Bool(true))
    }

    @Test("Emulator runs and produces frames")
    func testEmulatorRuns() async {
        g_frameReceived = false
        g_frameWidth = 0
        g_frameHeight = 0

        emu_set_frame_callback { buffer, width, height in
            guard buffer != nil else { return }
            g_frameReceived = true
            g_frameWidth = width
            g_frameHeight = height
        }

        emu_set_audio_callback { _, _ in }

        let task = Task.detached {
            let args = [
                "jzintv",
                "--execimg=\(Self.biosPath)/exec.bin",
                "--gromimg=\(Self.biosPath)/grom.bin",
                "--displaysize=0",
                Self.romPath
            ]
            let cArgs = args.map { strdup($0) }
            var argv = cArgs.map { UnsafeMutablePointer(mutating: $0) }
            let _ = emu_run(Int32(args.count), &argv)
            for ptr in cArgs { free(ptr) }
        }

        try? await Task.sleep(for: .seconds(3))
        emu_request_stop()
        try? await Task.sleep(for: .seconds(1))
        task.cancel()

        #expect(g_frameReceived, "Frame callback should have fired")
    }
}
