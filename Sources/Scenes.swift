import MetalKit

enum SceneStyle: Int, CaseIterable, Identifiable {
    case silk, stars, prism, spectrum, horizon, eclipse
    var id: Int { rawValue }
    var name: String { ["Silk", "Starfield", "Kaleidoscope", "Spectrum", "Horizon", "Eclipse"][id] }
}

struct Palette: Identifiable {
    let name: String
    let colors: [Int]
    var id: String { name }
    static let all = [
        Palette(name: "Iris", colors: [0x2874FF, 0x843AFF, 0xFF399D, 0xFFAB70]),
        Palette(name: "Glacier", colors: [0x4832EB, 0x1B87FF, 0x00EACC, 0xC3FFF5]),
        Palette(name: "Ember", colors: [0xA71C58, 0xFF352B, 0xFF8819, 0xFFDF83]),
        Palette(name: "Lagoon", colors: [0x006A97, 0x00B891, 0x89EA4F, 0xFFF68A]),
        Palette(name: "Lunar", colors: [0x576377, 0x93A0B6, 0xCBD4E4, 0xFFFFFF])
    ]
}

struct Uniforms {
    var viewport: SIMD4<Float>
    var sound: SIMD4<Float>
    var accents, motion: SIMD4<Float>
    var a, b, c, d: SIMD4<Float>

    init(size: CGSize, time: Float, scene: SceneStyle, palette: Palette, input: Features, intensity: Float = 1) {
        viewport = SIMD4(Float(size.width), Float(size.height), time, Float(scene.id))
        sound = SIMD4(input.bass, input.mids, input.treble, input.beat) * intensity
        accents = SIMD4(input.midHit * intensity, input.highHit * intensity,
                        min(1, input.waveAge), input.waveStrength * intensity)
        motion = SIMD4(intensity, input.contraction * intensity, 0, 0)
        func color(_ index: Int) -> SIMD4<Float> {
            let rgb = palette.colors[index]
            return SIMD4(Float(rgb >> 16), Float((rgb >> 8) & 255), Float(rgb & 255), 0) / 255
        }
        a = color(0); b = color(1); c = color(2); d = color(3)
    }
}

final class ScenePipeline {
    let device: MTLDevice
    let queue: MTLCommandQueue
    let pipeline: MTLRenderPipelineState

    init(url: URL) throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            throw NSError(domain: "Overtone", code: 1, userInfo: [NSLocalizedDescriptionKey: "Metal is unavailable."])
        }
        self.device = device
        self.queue = queue
        let code = try String(contentsOf: url, encoding: .utf8)
        let library = try device.makeLibrary(source: code, options: nil)
        let spec = MTLRenderPipelineDescriptor()
        spec.vertexFunction = library.makeFunction(name: "fullScreen")
        spec.fragmentFunction = library.makeFunction(name: "visual")
        spec.colorAttachments[0].pixelFormat = .bgra8Unorm
        pipeline = try device.makeRenderPipelineState(descriptor: spec)
    }

    func encode(_ command: MTLCommandBuffer, pass: MTLRenderPassDescriptor,
                uniforms: Uniforms, input: Features) {
        guard let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { return }
        var data = uniforms
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&data, length: MemoryLayout<Uniforms>.stride, index: 0)
        input.bands.withUnsafeBytes { bytes in
            encoder.setFragmentBytes(bytes.baseAddress!, length: bytes.count, index: 1)
        }
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
    }
}
