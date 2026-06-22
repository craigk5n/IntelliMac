import Foundation

/// Protocol for framebuffer access, enabling mock injection in tests.
public protocol FrameBufferProtocol: AnyObject {
    /// The latest rendered frame as RGBA8888 pixel data.
    var currentFrame: Data? { get }
    /// Frame dimensions.
    var width: Int { get }
    var height: Int { get }
    /// Incremented each time a new frame is written.
    var frameCount: UInt64 { get }
}

/// Double-buffered framebuffer for thread-safe frame delivery.
///
/// The emulation thread writes frames via `writeFrame()`.
/// The render thread reads frames via `currentFrame`.
/// An atomic swap ensures no tearing.
public final class FrameBuffer: FrameBufferProtocol {
    public private(set) var width: Int = 160
    public private(set) var height: Int = 200
    public private(set) var frameCount: UInt64 = 0

    private var bufferA: Data
    private var bufferB: Data
    private var readingA = true
    private let lock = NSLock()

    public init(width: Int = 160, height: Int = 200) {
        self.width = width
        self.height = height
        let size = width * height * 4 // RGBA8888
        bufferA = Data(count: size)
        bufferB = Data(count: size)
    }

    /// Called from the emulation thread to deliver a new frame.
    func writeFrame(_ pixels: UnsafePointer<UInt8>, width: Int, height: Int) {
        let size = width * height * 4
        lock.lock()
        if readingA {
            // Write to B, reader is on A
            bufferB.withUnsafeMutableBytes { ptr in
                guard let base = ptr.baseAddress else { return }
                memcpy(base, pixels, min(size, ptr.count))
            }
        } else {
            // Write to A, reader is on B
            bufferA.withUnsafeMutableBytes { ptr in
                guard let base = ptr.baseAddress else { return }
                memcpy(base, pixels, min(size, ptr.count))
            }
        }
        readingA = !readingA
        self.width = width
        self.height = height
        frameCount += 1
        lock.unlock()
    }

    /// Returns the latest complete frame for rendering.
    public var currentFrame: Data? {
        lock.lock()
        let frame = readingA ? bufferA : bufferB
        lock.unlock()
        return frame
    }
}
