import AppKit
import Foundation

/// Protocol for overlay image management.
protocol OverlayServiceProtocol {
    func loadOverlay(for romPath: String) -> NSImage?
    func setOverlay(imagePath: String, for romPath: String)
    func overlayDirectoryURL() -> URL
    var showKeyboardHints: Bool { get set }
}

/// Manages controller overlay images.
///
/// Overlays are PNG/JPEG images that display on top of the virtual keypad
/// to show game-specific button labels. Users supply their own due to
/// copyright restrictions on original Mattel overlay artwork.
final class OverlayService: OverlayServiceProtocol {
    private let fileManager: FileManager
    private let appSupportDir: URL

    /// Per-ROM overlay associations stored as [romBaseName: overlayFileName].
    private var associations: [String: String] {
        didSet { saveAssociations() }
    }

    var showKeyboardHints: Bool {
        get { UserDefaults.standard.bool(forKey: "showKeyboardHints") }
        set { UserDefaults.standard.set(newValue, forKey: "showKeyboardHints") }
    }

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager

        // Set up app support directory
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        appSupportDir = appSupport.appendingPathComponent("IntelliMac", isDirectory: true)

        // Create overlays directory if needed
        let overlaysDir = appSupportDir.appendingPathComponent("overlays", isDirectory: true)
        try? fileManager.createDirectory(at: overlaysDir, withIntermediateDirectories: true)

        // Load associations
        let assocPath = appSupportDir.appendingPathComponent("overlay_associations.json")
        if let data = try? Data(contentsOf: assocPath),
           let dict = try? JSONDecoder().decode([String: String].self, from: data) {
            associations = dict
        } else {
            associations = [:]
        }

        // Set default for keyboard hints
        if !UserDefaults.standard.contains(key: "showKeyboardHints") {
            UserDefaults.standard.set(true, forKey: "showKeyboardHints")
        }
    }

    /// Load overlay image for a ROM. Checks:
    /// 1. Explicit per-ROM association
    /// 2. Auto-detect by matching filename
    /// 3. Returns nil if no overlay found
    func loadOverlay(for romPath: String) -> NSImage? {
        let romBase = (romPath as NSString).deletingPathExtension
        let romName = (romBase as NSString).lastPathComponent

        // Check explicit association
        if let assocFile = associations[romName] {
            let path = overlayDirectoryURL().appendingPathComponent(assocFile)
            if let image = NSImage(contentsOf: path) {
                return image
            }
        }

        // Auto-detect: look for overlay with same base name
        let overlayDir = overlayDirectoryURL()
        let imageExtensions = ["png", "jpg", "jpeg"]
        for ext in imageExtensions {
            let candidate = overlayDir.appendingPathComponent("\(romName).\(ext)")
            if let image = NSImage(contentsOf: candidate) {
                return image
            }
        }

        return nil
    }

    /// Associate a specific overlay image with a ROM.
    func setOverlay(imagePath: String, for romPath: String) {
        let romBase = (romPath as NSString).deletingPathExtension
        let romName = (romBase as NSString).lastPathComponent
        let fileName = (imagePath as NSString).lastPathComponent
        associations[romName] = fileName
    }

    /// Returns the URL where users should place overlay images.
    func overlayDirectoryURL() -> URL {
        appSupportDir.appendingPathComponent("overlays", isDirectory: true)
    }

    // MARK: - Private

    private func saveAssociations() {
        let assocPath = appSupportDir.appendingPathComponent("overlay_associations.json")
        if let data = try? JSONEncoder().encode(associations) {
            try? data.write(to: assocPath)
        }
    }
}

extension UserDefaults {
    func contains(key: String) -> Bool {
        object(forKey: key) != nil
    }
}
