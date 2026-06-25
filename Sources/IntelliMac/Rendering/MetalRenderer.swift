import MetalKit
import SwiftUI
import EmulatorBridge

/// Wraps an MTKView for use in SwiftUI, rendering the emulator's framebuffer.
struct EmulatorDisplayView: NSViewRepresentable {
    let frameBuffer: FrameBufferProtocol

    func makeNSView(context: Context) -> MTKView {
        let mtkView = MTKView()
        mtkView.device = MTLCreateSystemDefaultDevice()
        mtkView.delegate = context.coordinator
        mtkView.preferredFramesPerSecond = 60
        mtkView.colorPixelFormat = .bgra8Unorm
        mtkView.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        context.coordinator.setup(device: mtkView.device!, pixelFormat: mtkView.colorPixelFormat)
        return mtkView
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        // No dynamic updates needed — the coordinator reads from frameBuffer each frame
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(frameBuffer: frameBuffer)
    }

    class Coordinator: NSObject, MTKViewDelegate {
        let frameBuffer: FrameBufferProtocol
        private var device: MTLDevice?
        private var commandQueue: MTLCommandQueue?
        private var pipelineState: MTLRenderPipelineState?
        private var texture: MTLTexture?
        private var vertexBuffer: MTLBuffer?
        private var lastFrameCount: UInt64 = 0

        init(frameBuffer: FrameBufferProtocol) {
            self.frameBuffer = frameBuffer
            super.init()
        }

        func setup(device: MTLDevice, pixelFormat: MTLPixelFormat) {
            self.device = device
            self.commandQueue = device.makeCommandQueue()

            // Create texture for the framebuffer
            let desc = MTLTextureDescriptor.texture2DDescriptor(
                pixelFormat: .rgba8Unorm,
                width: 160,
                height: 200,
                mipmapped: false
            )
            desc.usage = [.shaderRead]
            texture = device.makeTexture(descriptor: desc)

            // Create vertex buffer for a full-screen quad
            // Two triangles covering the full viewport, with UVs
            let vertices: [Float] = [
                // x,    y,   u,   v
                -1.0, -1.0,  0.0, 1.0,  // bottom-left
                 1.0, -1.0,  1.0, 1.0,  // bottom-right
                -1.0,  1.0,  0.0, 0.0,  // top-left
                 1.0,  1.0,  1.0, 0.0,  // top-right
            ]
            vertexBuffer = device.makeBuffer(
                bytes: vertices,
                length: vertices.count * MemoryLayout<Float>.size,
                options: .storageModeShared
            )

            // Create shader pipeline
            createPipeline(device: device, pixelFormat: pixelFormat)
        }

        private func createPipeline(device: MTLDevice, pixelFormat: MTLPixelFormat) {
            let shaderSource = """
            #include <metal_stdlib>
            using namespace metal;

            struct VertexOut {
                float4 position [[position]];
                float2 texCoord;
            };

            vertex VertexOut vertexShader(uint vid [[vertex_id]],
                                           constant float4 *vertices [[buffer(0)]]) {
                VertexOut out;
                float4 v = vertices[vid];
                out.position = float4(v.x, v.y, 0.0, 1.0);
                out.texCoord = float2(v.z, v.w);
                return out;
            }

            fragment float4 fragmentShader(VertexOut in [[stage_in]],
                                            texture2d<float> tex [[texture(0)]]) {
                constexpr sampler s(mag_filter::nearest, min_filter::nearest);
                return tex.sample(s, in.texCoord);
            }
            """

            do {
                let library = try device.makeLibrary(source: shaderSource, options: nil)
                let descriptor = MTLRenderPipelineDescriptor()
                descriptor.vertexFunction = library.makeFunction(name: "vertexShader")
                descriptor.fragmentFunction = library.makeFunction(name: "fragmentShader")
                descriptor.colorAttachments[0].pixelFormat = pixelFormat
                pipelineState = try device.makeRenderPipelineState(descriptor: descriptor)
            } catch {
                print("Failed to create pipeline: \(error)")
            }
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
            // Handle resize — aspect ratio is managed by the quad vertices
        }

        func draw(in view: MTKView) {
            guard let device = device,
                  let commandQueue = commandQueue,
                  let pipelineState = pipelineState,
                  let texture = texture,
                  let vertexBuffer = vertexBuffer,
                  let drawable = view.currentDrawable,
                  let descriptor = view.currentRenderPassDescriptor else { return }

            // Upload new frame data if available
            if frameBuffer.frameCount > lastFrameCount,
               let frameData = frameBuffer.currentFrame {
                lastFrameCount = frameBuffer.frameCount
                frameData.withUnsafeBytes { ptr in
                    guard let base = ptr.baseAddress else { return }
                    texture.replace(
                        region: MTLRegion(
                            origin: MTLOrigin(x: 0, y: 0, z: 0),
                            size: MTLSize(width: 160, height: 200, depth: 1)
                        ),
                        mipmapLevel: 0,
                        withBytes: base,
                        bytesPerRow: 160 * 4
                    )
                }
            }

            let commandBuffer = commandQueue.makeCommandBuffer()!
            let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor)!
            encoder.setRenderPipelineState(pipelineState)
            encoder.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
            encoder.setFragmentTexture(texture, index: 0)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
            encoder.endEncoding()

            commandBuffer.present(drawable)
            commandBuffer.commit()
        }
    }
}
