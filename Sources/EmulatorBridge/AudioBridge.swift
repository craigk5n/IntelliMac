import AVFoundation
import Foundation

/// Protocol for audio output, enabling mock injection in tests.
public protocol AudioBridgeProtocol: AnyObject {
    func start(sampleRate: Double) throws
    func stop()
    var isRunning: Bool { get }
}

/// Bridges jzIntv audio output to macOS audio hardware via AVAudioEngine.
///
/// Uses a lock-free ring buffer: the emulation thread writes PCM samples
/// and the AVAudioSourceNode render callback reads them.
public final class AudioBridge: AudioBridgeProtocol {
    public private(set) var isRunning = false

    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?

    // Ring buffer for lock-free audio transfer
    private let ringCapacity = 16384 // samples
    private var ringBuffer: [Int16]
    private var writePos = 0
    private var readPos = 0

    public init() {
        ringBuffer = [Int16](repeating: 0, count: ringCapacity)
    }

    /// Called from the emulation thread to enqueue audio samples.
    func enqueueSamples(_ samples: UnsafePointer<Int16>, count: Int) {
        for i in 0..<count {
            let next = (writePos + 1) % ringCapacity
            if next == readPos { break } // Ring full, drop samples
            ringBuffer[writePos] = samples[i]
            writePos = next
        }
    }

    public func start(sampleRate: Double = 48000) throws {
        guard !isRunning else { return }

        let engine = AVAudioEngine()
        let format = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: 1,
            interleaved: false
        )!

        let sourceNode = AVAudioSourceNode { [weak self] _, _, frameCount, bufferList -> OSStatus in
            guard let self = self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(bufferList)
            for buffer in ablPointer {
                let count = Int(frameCount)
                guard let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
                for i in 0..<count {
                    if self.readPos != self.writePos {
                        // Convert Int16 PCM to Float32
                        data[i] = Float(self.ringBuffer[self.readPos]) / 32768.0
                        self.readPos = (self.readPos + 1) % self.ringCapacity
                    } else {
                        data[i] = 0 // Silence when buffer is empty
                    }
                }
            }
            return noErr
        }

        engine.attach(sourceNode)
        engine.connect(sourceNode, to: engine.mainMixerNode, format: format)
        try engine.start()

        self.engine = engine
        self.sourceNode = sourceNode
        isRunning = true
    }

    public func stop() {
        engine?.stop()
        if let node = sourceNode {
            engine?.detach(node)
        }
        sourceNode = nil
        engine = nil
        isRunning = false
        writePos = 0
        readPos = 0
    }
}
