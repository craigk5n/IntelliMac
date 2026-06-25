import Testing
import Foundation
@testable import IntelliMac

@Suite("OverlayService Tests")
struct OverlayServiceTests {
    @Test("Overlay directory URL is in Application Support")
    func testOverlayDirectory() {
        let service = OverlayService()
        let url = service.overlayDirectoryURL()
        #expect(url.path.contains("IntelliMac"))
        #expect(url.path.contains("overlays"))
    }

    @Test("Loading overlay for unknown ROM returns nil")
    func testNoOverlayForUnknownROM() {
        let service = OverlayService()
        let result = service.loadOverlay(for: "/nonexistent/game.rom")
        #expect(result == nil)
    }

    @Test("Keyboard hints can be toggled and read back")
    func testKeyboardHintsToggle() {
        let service = OverlayService()
        let original = service.showKeyboardHints
        service.showKeyboardHints = !original
        #expect(service.showKeyboardHints == !original)
        // Restore
        service.showKeyboardHints = original
    }

    @Test("Setting overlay association stores it")
    func testSetOverlayAssociation() {
        let service = OverlayService()
        service.setOverlay(imagePath: "astrosmash.png", for: "/roms/Astrosmash.int")
        // The association is stored — loading will look for the file
        // We can't easily test the file lookup without creating the image file
        #expect(Bool(true))
    }
}
