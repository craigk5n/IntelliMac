import SwiftUI
import EmulatorBridge
import UniformTypeIdentifiers

/// ViewModel managing the emulator lifecycle and state.
@Observable
final class EmulatorViewModel {
    private(set) var emulatorState: EmulatorState = .idle
    private(set) var statusMessage: String = "No ROM loaded"
    private(set) var currentROMPath: String? = nil

    let bridge: EmulatorBridge
    let inputMapper: InputMapper
    let romLoader: ROMLoader

    var biosPath: String?

    init(bridge: EmulatorBridge = EmulatorBridge(),
         inputMapper: InputMapper = InputMapper(),
         romLoader: ROMLoader = ROMLoader()) {
        self.bridge = bridge
        self.inputMapper = inputMapper
        self.romLoader = romLoader
        self.biosPath = romLoader.findBIOSPath()
    }

    func openROM() {
        let panel = NSOpenPanel()
        panel.title = "Open ROM"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.treatsFilePackagesAsDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        let ext = url.pathExtension.lowercased()
        guard ["rom", "bin", "int", "itv"].contains(ext) else {
            statusMessage = "Unsupported file type: .\(ext)"
            return
        }
        loadROM(at: url.path)
    }

    func loadROM(at path: String) {
        guard let biosPath = biosPath else {
            statusMessage = "BIOS files not found. Set path in Settings."
            emulatorState = .error("BIOS not found")
            return
        }

        // Stop any running emulation
        if emulatorState == .running || emulatorState == .paused {
            bridge.stop()
        }

        // Ensure a .cfg sidecar exists alongside the ROM (jzIntv finds it automatically).
        // findCFGFile checks for existing; generateHeuristicCFG writes one if missing.
        if romLoader.findCFGFile(for: path) == nil {
            _ = romLoader.generateHeuristicCFG(for: path)
        }

        do {
            try bridge.start(romPath: path, biosPath: biosPath, cfgPath: nil)
            currentROMPath = path
            emulatorState = .running
            statusMessage = "Running: \((path as NSString).lastPathComponent)"

            // Start audio
            try? bridge.audioBridge.start(sampleRate: 48000)
        } catch let error as EmulatorError {
            switch error {
            case .romNotFound(let p):
                statusMessage = "ROM not found: \(p)"
            case .biosNotFound(let p):
                statusMessage = "BIOS not found in: \(p)"
            case .alreadyRunning:
                statusMessage = "Emulator already running"
            case .initializationFailed:
                statusMessage = "Failed to initialize emulator"
            }
            emulatorState = .error(statusMessage)
        } catch {
            statusMessage = "Error: \(error.localizedDescription)"
            emulatorState = .error(statusMessage)
        }
    }

    func togglePause() {
        switch emulatorState {
        case .running:
            bridge.pause()
            emulatorState = .paused
            statusMessage = "Paused"
        case .paused:
            bridge.resume()
            emulatorState = .running
            statusMessage = "Running"
        default:
            break
        }
    }

    func reset() {
        guard emulatorState == .running || emulatorState == .paused else { return }
        bridge.reset()
        if emulatorState == .paused {
            bridge.resume()
            emulatorState = .running
        }
        statusMessage = "Reset"
    }

    func stop() {
        bridge.stop()
        bridge.audioBridge.stop()
        emulatorState = .idle
        statusMessage = "Stopped"
    }

    func handleKeyDown(keyCode: UInt16) {
        guard let event = inputMapper.eventName(for: keyCode) else { return }
        bridge.sendInput(event: event, pressed: true)
    }

    func handleKeyUp(keyCode: UInt16) {
        guard let event = inputMapper.eventName(for: keyCode) else { return }
        bridge.sendInput(event: event, pressed: false)
    }
}
