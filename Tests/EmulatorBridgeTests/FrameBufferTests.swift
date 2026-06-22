import Testing
@testable import EmulatorBridge

@Suite("FrameBuffer Tests")
struct FrameBufferTests {
    @Test("Initial frame count is zero")
    func testInitialFrameCount() {
        let fb = FrameBuffer()
        #expect(fb.frameCount == 0)
    }

    @Test("Initial dimensions are 160x200")
    func testInitialDimensions() {
        let fb = FrameBuffer()
        #expect(fb.width == 160)
        #expect(fb.height == 200)
    }

    @Test("Current frame is initially zeroed")
    func testInitialFrame() {
        let fb = FrameBuffer()
        let frame = fb.currentFrame
        #expect(frame != nil)
        #expect(frame!.count == 160 * 200 * 4)
        #expect(frame!.allSatisfy { $0 == 0 })
    }

    @Test("Writing a frame increments frame count")
    func testWriteIncrementsCount() {
        let fb = FrameBuffer()
        let pixels = [UInt8](repeating: 128, count: 160 * 200 * 4)
        pixels.withUnsafeBufferPointer { buf in
            fb.writeFrame(buf.baseAddress!, width: 160, height: 200)
        }
        #expect(fb.frameCount == 1)
    }

    @Test("Written frame data is readable")
    func testWrittenFrameReadable() {
        let fb = FrameBuffer()
        var pixels = [UInt8](repeating: 0, count: 160 * 200 * 4)
        // Set first pixel to red (R=255, G=0, B=0, A=255)
        pixels[0] = 255; pixels[1] = 0; pixels[2] = 0; pixels[3] = 255
        pixels.withUnsafeBufferPointer { buf in
            fb.writeFrame(buf.baseAddress!, width: 160, height: 200)
        }
        let frame = fb.currentFrame!
        #expect(frame[0] == 255) // R
        #expect(frame[1] == 0)   // G
        #expect(frame[2] == 0)   // B
        #expect(frame[3] == 255) // A
    }

    @Test("Multiple writes produce correct latest frame")
    func testMultipleWrites() {
        let fb = FrameBuffer()
        let size = 160 * 200 * 4
        let pixels1 = [UInt8](repeating: 100, count: size)
        let pixels2 = [UInt8](repeating: 200, count: size)

        pixels1.withUnsafeBufferPointer { buf in
            fb.writeFrame(buf.baseAddress!, width: 160, height: 200)
        }
        pixels2.withUnsafeBufferPointer { buf in
            fb.writeFrame(buf.baseAddress!, width: 160, height: 200)
        }

        #expect(fb.frameCount == 2)
        let frame = fb.currentFrame!
        #expect(frame[0] == 200)
    }
}
