import SwiftUI
import Foundation

/// ViewModel for the ROM browser sidebar.
@Observable
final class ROMBrowserViewModel {
    var roms: [ROMFile] = []
    var searchText: String = ""
    var selectedROM: ROMFile? = nil
    var playingROM: ROMFile? = nil
    var isScanning = false

    private let discoveryService: ROMDiscoveryService
    private let onLoadROM: (String) -> Void
    private var lastLoadTime: Date = .distantPast

    /// Filtered list based on search text.
    var filteredROMs: [ROMFile] {
        if searchText.isEmpty { return roms }
        return roms.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText)
        }
    }

    /// Favorites from the filtered list.
    var favoritedROMs: [ROMFile] {
        filteredROMs.filter { favorites.contains($0.id) }
    }

    /// Non-favorites from the filtered list.
    var unfavoritedROMs: [ROMFile] {
        filteredROMs.filter { !favorites.contains($0.id) }
    }

    // MARK: - Favorites

    private var favorites: Set<String> {
        get {
            Set(UserDefaults.standard.stringArray(forKey: "favoriteROMs") ?? [])
        }
        set {
            UserDefaults.standard.set(Array(newValue), forKey: "favoriteROMs")
        }
    }

    func isFavorite(_ rom: ROMFile) -> Bool {
        favorites.contains(rom.id)
    }

    func toggleFavorite(_ rom: ROMFile) {
        var favs = favorites
        if favs.contains(rom.id) {
            favs.remove(rom.id)
        } else {
            favs.insert(rom.id)
        }
        favorites = favs
    }

    init(discoveryService: ROMDiscoveryService = ROMDiscoveryService(),
         onLoadROM: @escaping (String) -> Void) {
        self.discoveryService = discoveryService
        self.onLoadROM = onLoadROM

        // Auto-scan configured directories
        if !discoveryService.romDirectories.isEmpty {
            rescan()
        }

        // If no ROMs found, try known default locations
        if roms.isEmpty {
            let home = NSHomeDirectory()
            let defaultPaths = [
                "\(home)/programs/Intellivision",
                "\(home)/ROMs/Intellivision",
                "\(home)/Documents/Intellivision",
            ]
            for path in defaultPaths {
                let url = URL(fileURLWithPath: path)
                let found = discoveryService.scanDirectory(url)
                if !found.isEmpty {
                    roms = found
                    // Save this directory for future launches
                    var dirs = discoveryService.romDirectories
                    dirs.append(url)
                    discoveryService.romDirectories = dirs
                    break
                }
            }
        }
    }

    func loadSelectedROM() {
        guard let rom = selectedROM else { return }
        loadROM(rom)
    }

    func loadROM(_ rom: ROMFile) {
        // Debounce: ignore loads within 1 second of last load
        let now = Date()
        guard now.timeIntervalSince(lastLoadTime) > 1.0 else { return }
        lastLoadTime = now

        selectedROM = rom
        playingROM = rom
        onLoadROM(rom.url.path)
    }

    func addDirectory() {
        let panel = NSOpenPanel()
        panel.title = "Choose ROM Directory"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        var dirs = discoveryService.romDirectories
        if !dirs.contains(url) {
            dirs.append(url)
            discoveryService.romDirectories = dirs
        }
        rescan()
    }

    /// Scan a specific directory without saving it as a configured directory.
    /// Used for quick one-time scanning.
    func scanDirectory(_ url: URL) {
        roms = discoveryService.scanDirectory(url)
    }

    func rescan() {
        isScanning = true
        roms = discoveryService.scanAllDirectories()
        isScanning = false
    }
}
