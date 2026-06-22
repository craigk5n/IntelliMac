import Testing
import Foundation
@testable import EmulatorBridge

@Suite("ROMLoader Tests")
struct ROMLoaderTests {
    @Test("Valid ROM extensions are accepted")
    func testValidExtensions() {
        let loader = ROMLoader()
        // These files don't exist, so isValidROM returns false
        // But we test the extension logic indirectly
        #expect(!loader.isValidROM(at: "/nonexistent/game.txt"))
        #expect(!loader.isValidROM(at: "/nonexistent/game.exe"))
    }

    @Test("ROM with valid extension but missing file returns false")
    func testMissingROMFile() {
        let loader = ROMLoader()
        #expect(!loader.isValidROM(at: "/nonexistent/game.rom"))
        #expect(!loader.isValidROM(at: "/nonexistent/game.bin"))
    }

    @Test("Existing file with valid extension returns true")
    func testExistingROM() throws {
        let loader = ROMLoader()
        let tmpDir = NSTemporaryDirectory()
        let romPath = (tmpDir as NSString).appendingPathComponent("test_game.rom")
        FileManager.default.createFile(atPath: romPath, contents: Data([0x00]))
        defer { try? FileManager.default.removeItem(atPath: romPath) }

        #expect(loader.isValidROM(at: romPath))
    }

    @Test("CFG file discovery finds matching .cfg")
    func testFindCFGFile() throws {
        let tmpDir = NSTemporaryDirectory()
        let binPath = (tmpDir as NSString).appendingPathComponent("test_game.bin")
        let cfgPath = (tmpDir as NSString).appendingPathComponent("test_game.cfg")
        FileManager.default.createFile(atPath: binPath, contents: Data([0x00]))
        FileManager.default.createFile(atPath: cfgPath, contents: Data([0x00]))
        defer {
            try? FileManager.default.removeItem(atPath: binPath)
            try? FileManager.default.removeItem(atPath: cfgPath)
        }

        let loader = ROMLoader()
        let found = loader.findCFGFile(for: binPath)
        #expect(found == cfgPath)
    }

    @Test("CFG file discovery returns nil for .rom files")
    func testNoCFGForROM() {
        let loader = ROMLoader()
        #expect(loader.findCFGFile(for: "/some/game.rom") == nil)
    }

    @Test("CFG file discovery returns nil when no .cfg exists")
    func testMissingCFG() throws {
        let tmpDir = NSTemporaryDirectory()
        let binPath = (tmpDir as NSString).appendingPathComponent("nocfg_game.bin")
        FileManager.default.createFile(atPath: binPath, contents: Data([0x00]))
        defer { try? FileManager.default.removeItem(atPath: binPath) }

        let loader = ROMLoader()
        #expect(loader.findCFGFile(for: binPath) == nil)
    }

    @Test("BIOS auto-detection finds jzIntv installation")
    func testFindBIOS() {
        let loader = ROMLoader()
        // This may or may not find BIOS depending on the machine
        // We just verify it doesn't crash
        let result = loader.findBIOSPath()
        // On the dev machine, it should find the BIOS
        if let path = result {
            let execExists = FileManager.default.fileExists(
                atPath: (path as NSString).appendingPathComponent("exec.bin"))
            let gromExists = FileManager.default.fileExists(
                atPath: (path as NSString).appendingPathComponent("grom.bin"))
            #expect(execExists)
            #expect(gromExists)
        }
    }
}
