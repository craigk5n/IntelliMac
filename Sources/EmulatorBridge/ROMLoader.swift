import Foundation

/// Protocol for ROM and BIOS file discovery.
public protocol ROMLoaderProtocol {
    func findBIOSPath() -> String?
    func isValidROM(at path: String) -> Bool
    func findCFGFile(for romPath: String) -> String?
}

/// Discovers BIOS ROMs and validates game ROM files.
public final class ROMLoader: ROMLoaderProtocol {
    private let fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    /// Search known locations for exec.bin and grom.bin.
    /// Returns the directory path if both are found, nil otherwise.
    public func findBIOSPath() -> String? {
        let home = NSHomeDirectory()
        let searchPaths = [
            // Common jzIntv installation locations
            "\(home)/programs/jzintv-20200712-osx-sdl2/bin",
            "\(home)/programs/jzintv/bin",
            "\(home)/.jzintv",
            "\(home)/.jzintv/rom",
            "/usr/local/share/jzintv/rom",
        ]

        // Also search for any jzintv-* directories
        let programsDir = "\(home)/programs"
        if let contents = try? fileManager.contentsOfDirectory(atPath: programsDir) {
            let jzintvDirs = contents
                .filter { $0.hasPrefix("jzintv") }
                .map { "\(programsDir)/\($0)/bin" }

            for path in jzintvDirs + searchPaths {
                if hasBIOSFiles(in: path) {
                    return path
                }
            }
        } else {
            for path in searchPaths {
                if hasBIOSFiles(in: path) {
                    return path
                }
            }
        }

        return nil
    }

    /// Check if a file is a valid ROM type by extension.
    public func isValidROM(at path: String) -> Bool {
        let ext = (path as NSString).pathExtension.lowercased()
        let validExtensions = ["rom", "bin", "int", "itv"]
        guard validExtensions.contains(ext) else { return false }
        return fileManager.fileExists(atPath: path)
    }

    /// Find a matching .cfg file for a .bin ROM.
    /// Looks for same-name .cfg in the same directory.
    public func findCFGFile(for romPath: String) -> String? {
        let ext = (romPath as NSString).pathExtension.lowercased()
        guard ext == "bin" || ext == "int" || ext == "itv" else { return nil }

        let basePath = (romPath as NSString).deletingPathExtension
        let cfgPath = basePath + ".cfg"

        if fileManager.fileExists(atPath: cfgPath) {
            return cfgPath
        }

        // Try uppercase
        let cfgPathUpper = basePath + ".CFG"
        if fileManager.fileExists(atPath: cfgPathUpper) {
            return cfgPathUpper
        }

        return nil
    }

    // MARK: - Private

    private func hasBIOSFiles(in directory: String) -> Bool {
        let execPath = (directory as NSString).appendingPathComponent("exec.bin")
        let gromPath = (directory as NSString).appendingPathComponent("grom.bin")
        return fileManager.fileExists(atPath: execPath) &&
               fileManager.fileExists(atPath: gromPath)
    }
}
