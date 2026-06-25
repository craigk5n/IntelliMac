import Testing
import Foundation
@testable import CEmulatorCore

// Global state for C callbacks (C function pointers cannot capture closures)
private var g_frameReceived = false
private var g_frameWidth: Int32 = 0
private var g_frameHeight: Int32 = 0

@Suite("Smoke Tests")
struct SmokeTests {

    // MARK: - Asset resolution
    //
    // BIOS (exec.bin/grom.bin) and game ROMs are copyrighted and cannot be
    // committed or provided in CI. We resolve them at runtime in this order:
    //   1. Explicit env override (INTELLIMAC_BIOS_DIR / INTELLIMAC_TEST_ROM)
    //   2. Standard jzIntv install locations
    //   3. nil -> the dependent tests skip cleanly (never fail elsewhere)

    /// Directory containing exec.bin and grom.bin, or nil if unavailable.
    static let biosDir: String? = resolveBIOSDir()

    /// Path to a game ROM for the boot test, or nil if unavailable.
    static let romPath: String? = resolveTestROM()

    static var biosAvailable: Bool { biosDir != nil }
    static var romAvailable: Bool { romPath != nil }
    static var emulationAssetsAvailable: Bool { biosDir != nil && romPath != nil }

    private static func resolveBIOSDir() -> String? {
        let fm = FileManager.default
        func hasBIOS(_ dir: String) -> Bool {
            fm.fileExists(atPath: (dir as NSString).appendingPathComponent("exec.bin")) &&
            fm.fileExists(atPath: (dir as NSString).appendingPathComponent("grom.bin"))
        }

        // 1. Explicit override
        if let override = ProcessInfo.processInfo.environment["INTELLIMAC_BIOS_DIR"], hasBIOS(override) {
            return override
        }

        // 2. Standard jzIntv install locations
        let home = NSHomeDirectory()
        var candidates = [
            "\(home)/.jzintv",
            "\(home)/.jzintv/rom",
            "/usr/local/share/jzintv/rom",
        ]
        // Prepend any ~/programs/jzintv*/bin directories
        let programs = "\(home)/programs"
        if let entries = try? fm.contentsOfDirectory(atPath: programs) {
            let jzintvBins = entries
                .filter { $0.hasPrefix("jzintv") }
                .sorted()
                .map { "\(programs)/\($0)/bin" }
            candidates.insert(contentsOf: jzintvBins, at: 0)
        }
        return candidates.first(where: hasBIOS)
    }

    private static func resolveTestROM() -> String? {
        let fm = FileManager.default
        let romExtensions: Set<String> = ["int", "bin", "rom", "itv"]

        func firstROM(in dir: String) -> String? {
            guard let entries = try? fm.contentsOfDirectory(atPath: dir) else { return nil }
            return entries
                .sorted()
                .first { romExtensions.contains(($0 as NSString).pathExtension.lowercased()) }
                .map { (dir as NSString).appendingPathComponent($0) }
        }

        // 1. Explicit override
        if let override = ProcessInfo.processInfo.environment["INTELLIMAC_TEST_ROM"],
           fm.fileExists(atPath: override) {
            return override
        }

        // 2. Standard ROM locations
        let home = NSHomeDirectory()
        let romDirs = [
            "\(home)/programs/Intellivision",
            "\(home)/.jzintv/roms",
            "\(home)/Documents/Intellivision",
        ]
        for dir in romDirs {
            if let rom = firstROM(in: dir) { return rom }
        }
        return nil
    }

    // MARK: - Asset-free tests (always run)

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

    // MARK: - Asset-dependent tests (skip when BIOS/ROM unavailable)

    @Test("BIOS files are available", .enabled(if: SmokeTests.biosAvailable))
    func testBIOSExists() throws {
        let dir = try #require(Self.biosDir)
        let fm = FileManager.default
        #expect(fm.fileExists(atPath: (dir as NSString).appendingPathComponent("exec.bin")), "exec.bin not found")
        #expect(fm.fileExists(atPath: (dir as NSString).appendingPathComponent("grom.bin")), "grom.bin not found")
    }

    @Test("Test ROM is available", .enabled(if: SmokeTests.romAvailable))
    func testROMExists() throws {
        let rom = try #require(Self.romPath)
        #expect(FileManager.default.fileExists(atPath: rom), "Test ROM not found")
    }

    @Test("Emulator runs and produces frames", .enabled(if: SmokeTests.emulationAssetsAvailable))
    func testEmulatorRuns() async throws {
        let biosDir = try #require(Self.biosDir)
        let romPath = try #require(Self.romPath)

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
                "--execimg=\(biosDir)/exec.bin",
                "--gromimg=\(biosDir)/grom.bin",
                "--displaysize=0",
                romPath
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
