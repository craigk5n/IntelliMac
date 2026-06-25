import Foundation

/// Represents a discovered ROM file in the library.
struct ROMFile: Identifiable, Hashable {
    let id: String  // Full path
    let url: URL
    let displayName: String
    let fileExtension: String
    let fileSize: Int64

    init(url: URL) {
        self.url = url
        self.id = url.path
        self.fileExtension = url.pathExtension.lowercased()

        // Clean up display name: remove extension and common suffixes like "(NA)"
        var name = url.deletingPathExtension().lastPathComponent
        // Keep parenthetical info but trim it for cleaner display
        self.displayName = name

        self.fileSize = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
    }
}
