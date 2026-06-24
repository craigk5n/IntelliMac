import CEmulatorCore
import Foundation

/// Possible states of the emulator.
public enum EmulatorState: Equatable, Sendable {
    case idle
    case running
    case paused
    case error(String)
}

/// Protocol defining the emulator core interface for testability.
public protocol EmulatorCoreProtocol: AnyObject {
    func start(romPath: String, biosPath: String, cfgPath: String?) throws
    func pause()
    func resume()
    func reset()
    func stop()
    func sendInput(event: String, pressed: Bool)
    var state: EmulatorState { get }
    var frameBuffer: FrameBufferProtocol { get }
    var audioBridge: AudioBridgeProtocol { get }
}

/// Errors thrown by the emulator bridge.
public enum EmulatorError: Error, Equatable {
    case biosNotFound(String)
    case romNotFound(String)
    case alreadyRunning
    case initializationFailed
}

/// Bridge between Swift and the jzIntv C emulation core.
public final class EmulatorBridge: EmulatorCoreProtocol {
    public private(set) var state: EmulatorState = .idle
    public let frameBuffer: FrameBufferProtocol
    public let audioBridge: AudioBridgeProtocol

    private var emulationThread: Thread?
    private var romPath: String?
    private var biosPath: String?
    private var cfgPath: String?
    private let emulationFinished = DispatchSemaphore(value: 1)

    public init(frameBuffer: FrameBufferProtocol = FrameBuffer(),
                audioBridge: AudioBridgeProtocol = AudioBridge()) {
        self.frameBuffer = frameBuffer
        self.audioBridge = audioBridge
    }

    public func start(romPath: String, biosPath: String, cfgPath: String? = nil) throws {
        // If still running, stop first and wait
        if state != .idle {
            stop()
        }

        // Verify ROM exists
        guard FileManager.default.fileExists(atPath: romPath) else {
            throw EmulatorError.romNotFound(romPath)
        }

        // Verify BIOS files exist
        let execPath = (biosPath as NSString).appendingPathComponent("exec.bin")
        let gromPath = (biosPath as NSString).appendingPathComponent("grom.bin")
        guard FileManager.default.fileExists(atPath: execPath),
              FileManager.default.fileExists(atPath: gromPath) else {
            throw EmulatorError.biosNotFound(biosPath)
        }

        self.romPath = romPath
        self.biosPath = biosPath
        self.cfgPath = cfgPath

        // Install callbacks before starting the emulation thread
        installCallbacks()

        // Start emulation on a dedicated thread
        state = .running
        let thread = Thread { [weak self] in
            self?.runEmulation()
        }
        thread.name = "jzIntv Emulation"
        thread.qualityOfService = .userInteractive
        emulationThread = thread
        thread.start()
    }

    public func pause() {
        guard state == .running else { return }
        emu_request_pause()
        state = .paused
    }

    public func resume() {
        guard state == .paused else { return }
        emu_request_pause()
        state = .running
    }

    public func reset() {
        emu_request_reset()
    }

    public func stop() {
        guard state == .running || state == .paused else { return }
        emu_request_stop()
        state = .idle
        // Wait for the emulation thread to actually finish (up to 3 seconds)
        _ = emulationFinished.wait(timeout: .now() + 3)
        emulationFinished.signal()
    }

    public func sendInput(event: String, pressed: Bool) {
        emu_inject_input(event, pressed ? 1 : 0)
    }

    // MARK: - Private

    private func installCallbacks() {
        // Store references in globals so C callbacks can access them
        EmulatorBridge.sharedFrameBuffer = frameBuffer as? FrameBuffer
        EmulatorBridge.sharedAudioBridge = audioBridge as? AudioBridge

        emu_set_frame_callback(EmulatorBridge.frameCallback)
        emu_set_audio_callback(EmulatorBridge.audioCallback)
    }

    // Global references for C callback access (C function pointers can't capture)
    static var sharedFrameBuffer: FrameBuffer?
    static var sharedAudioBridge: AudioBridge?

    private static let frameCallback: emu_frame_callback_t = { buffer, width, height in
        guard let buffer = buffer else { return }
        EmulatorBridge.sharedFrameBuffer?.writeFrame(buffer, width: Int(width), height: Int(height))
    }

    private static let audioCallback: emu_audio_callback_t = { samples, count in
        guard let samples = samples else { return }
        EmulatorBridge.sharedAudioBridge?.enqueueSamples(samples, count: Int(count))
    }

    private func runEmulation() {
        emulationFinished.wait()
        defer { emulationFinished.signal() }

        guard let romPath = romPath, let biosPath = biosPath else { return }

        // Build argv for jzintv_entry_point
        // Note: jzIntv finds .cfg files automatically by replacing the ROM extension;
        // there is no --cfgfile flag. generateHeuristicCFG() writes the CFG alongside the ROM.
        var args = [
            "jzintv",
            "--execimg=\(biosPath)/exec.bin",
            "--gromimg=\(biosPath)/grom.bin",
            "--displaysize=0",
        ]

        // Pass ECS BIOS if available (some games require it)
        let ecsPath = (biosPath as NSString).appendingPathComponent("ecs.bin")
        if FileManager.default.fileExists(atPath: ecsPath) {
            args.append("--ecsimg=\(ecsPath)")
        }

        args.append(romPath)

        // Convert to C-style argv
        let cArgs = args.map { strdup($0) }
        var argv = cArgs.map { UnsafeMutablePointer(mutating: $0) }

        let result = emu_run(Int32(args.count), &argv)

        // Free the C strings
        for ptr in cArgs { free(ptr) }

        DispatchQueue.main.async { [weak self] in
            if result != 0 {
                self?.state = .error("Emulator exited with code \(result)")
            } else {
                self?.state = .idle
            }
        }
    }
}
