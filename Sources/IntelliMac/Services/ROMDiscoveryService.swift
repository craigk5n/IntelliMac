import Foundation

/// Protocol for ROM file discovery.
protocol ROMDiscoveryServiceProtocol {
    func scanDirectory(_ url: URL) -> [ROMFile]
    var romDirectories: [URL] { get set }
}

/// Scans directories for Intellivision ROM files.
final class ROMDiscoveryService: ROMDiscoveryServiceProtocol {
    private let fileManager: FileManager
    private let validExtensions: Set<String> = ["rom", "bin", "int", "itv"]

    private let defaultsKey = "romDirectories"

    var romDirectories: [URL] {
        get {
            guard let bookmarks = UserDefaults.standard.array(forKey: defaultsKey) as? [Data] else {
                return []
            }
            return bookmarks.compactMap { data in
                var stale = false
                return try? URL(resolvingBookmarkData: data, options: .withSecurityScope, bookmarkDataIsStale: &stale)
            }
        }
        set {
            let bookmarks = newValue.compactMap { url -> Data? in
                try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
            }
            UserDefaults.standard.set(bookmarks, forKey: defaultsKey)
        }
    }

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    /// Scan a directory for ROM files (non-recursive).
    func scanDirectory(_ url: URL) -> [ROMFile] {
        guard let contents = try? fileManager.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        return contents
            .filter { validExtensions.contains($0.pathExtension.lowercased()) }
            .map { ROMFile(url: $0) }
            .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    /// Scan all configured directories.
    func scanAllDirectories() -> [ROMFile] {
        var allROMs: [ROMFile] = []
        for dir in romDirectories {
            allROMs.append(contentsOf: scanDirectory(dir))
        }
        // Deduplicate by path
        var seen = Set<String>()
        return allROMs.filter { seen.insert($0.id).inserted }
    }
}
