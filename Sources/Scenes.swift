import MetalKit

enum SceneStyle: Int, CaseIterable, Identifiable {
    case silk, stars, prism, spectrum, horizon, eclipse, resonance, abstract, strata, bloom, wildfire, riptide
    case rotor, gateway, beacons, delta
    case orbit, slipstream, lumen, vortex
    case ambientSilk, ambientAbstract, ambientWildfire, ambientBloom
    var id: Int { rawValue }

    // Keep separate gallery IDs and saved palettes while sharing each renderer.
    var artwork: SceneStyle {
        switch self {
        case .ambientSilk: .silk
        case .ambientAbstract: .abstract
        case .ambientWildfire: .wildfire
        case .ambientBloom: .bloom
        default: self
        }
    }

    var isAmbient: Bool {
        switch self {
        case .orbit, .slipstream, .lumen, .vortex: true
        default: artwork != self
        }
    }
    static let ambient = allCases.filter(\.isAmbient)
    static let reactive = allCases.filter { !$0.isAmbient }

    func advanced(by change: Int) -> SceneStyle {
        // Cycling through the reactive gallery must not stop a listening session.
        let group = isAmbient ? Self.ambient : Self.reactive
        let index = group.firstIndex(of: self)!
        return group[(index + change + group.count) % group.count]
    }

    var name: String {
        ["Silk", "Starfield", "Kaleidoscope", "Spectrum", "Horizon", "Eclipse",
         "Resonance", "Abstract", "Strata", "Bloom", "Wildfire", "Riptide",
         "Rotor", "Gateway", "Beacons", "Delta", "Orbit", "Slipstream", "Lumen", "Vortex"][artwork.id]
    }
    var shortcut: String {
        switch self {
        case .bloom: "0"
        case .wildfire: "-"
        case .riptide: "="
        case .rotor: "r"
        case .gateway: "g"
        case .beacons: "b"
        case .delta: "d"
        case .orbit: "o"
        case .slipstream: "s"
        case .lumen: "l"
        case .vortex: "v"
        case .ambientSilk: "k"
        case .ambientAbstract: "a"
        case .ambientWildfire: "w"
        case .ambientBloom: "m"
        default: String(id + 1)
        }
    }

    // The original scenes share one palette. The new studies each start
    // with their gallery colours and remember changes independently.
    var signaturePalette: Palette? {
        switch artwork {
        case .strata: .lunar
        case .bloom, .delta: .iris
        case .wildfire: .ember
        case .riptide: .lagoon
        case .rotor, .gateway, .beacons, .lumen: .neon
        case .orbit: .candy
        case .slipstream: .glacier
        case .vortex: .sunset
        default: isAmbient ? .iris : nil
        }
    }
}

struct Palette: Identifiable {
    let name: String
    let colors: [Int]
    var id: String { name }
    static let iris = Palette(name: "Iris", colors: [0x2874FF, 0x843AFF, 0xFF399D, 0xFFAB70])
    static let glacier = Palette(name: "Glacier", colors: [0x4832EB, 0x1B87FF, 0x00EACC, 0xC3FFF5])
    static let ember = Palette(name: "Ember", colors: [0xA71C58, 0xFF352B, 0xFF8819, 0xFFDF83])
    static let lagoon = Palette(name: "Lagoon", colors: [0x006A97, 0x00B891, 0x89EA4F, 0xFFF68A])
    static let neon = Palette(name: "Neon", colors: [0x234EFF, 0x13E4FF, 0xFF1428, 0xFF9F24])
    static let lunar = Palette(name: "Lunar", colors: [0x576377, 0x93A0B6, 0xCBD4E4, 0xFFFFFF])
    static let solar = Palette(name: "Solar", colors: [0xB65309, 0xFF9E0B, 0xFFDA31, 0xFFF6C2])
    static let rose = Palette(name: "Rose", colors: [0xA20C49, 0xF52164, 0xFF76A1, 0xFFD3D8])
    static let jade = Palette(name: "Jade", colors: [0x016252, 0x00B965, 0x2EFDB3, 0xC4FFEA])
    static let violet = Palette(name: "Violet", colors: [0x4319C4, 0x862EFF, 0xC582FF, 0xF2DEFF])
    static let sunset = Palette(name: "Sunset", colors: [0x37248B, 0xBB397C, 0xFF713E, 0xFFC86C])
    static let candy = Palette(name: "Candy", colors: [0x0DDCDC, 0xFFF588, 0xFF75BB, 0xA85EFF])
    static let all: [Palette] = [
        .iris, .glacier, .ember, .lagoon, .neon, .lunar,
        .solar, .rose, .jade, .violet, .sunset, .candy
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
    private static let silence = Features()
    let device: MTLDevice
    let queue: MTLCommandQueue
    let pipeline: MTLRenderPipelineState
    private let resonance: MTLRenderPipelineState
    private let strata, bloom, wildfire, riptide: MTLRenderPipelineState
    private let rotor, gateway, beacons, delta: MTLRenderPipelineState
    private let orbit, slipstream, lumen, vortex, motes: MTLRenderPipelineState
    private let lamps, wires: MTLRenderPipelineState
    private let fireParticles: MTLRenderPipelineState
    private var heat: MTLTexture?
    private let sculpture: MTLTexture
    private let abstract: AbstractRenderer

    init(url: URL) throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            throw NSError(domain: "Overtone", code: 1, userInfo: [NSLocalizedDescriptionKey: "Metal is unavailable."])
        }
        self.device = device
        self.queue = queue
        let resources = url.deletingLastPathComponent()
        let files = [url] + ["Resonance", "Abstract", "Strata", "Bloom", "Wildfire", "Riptide",
                             "Neon", "Ambient"].map {
            resources.appendingPathComponent("\($0).metal")
        }
        let code = try files.map { try String(contentsOf: $0, encoding: .utf8) }.joined(separator: "\n")
        let library = try device.makeLibrary(source: code, options: nil)
        abstract = try AbstractRenderer(device: device, library: library)
        func screen(_ fragment: String, vertex: String = "fullScreen",
                    additive: Bool = false) throws -> MTLRenderPipelineState {
            let spec = MTLRenderPipelineDescriptor()
            spec.vertexFunction = library.makeFunction(name: vertex)
            spec.fragmentFunction = library.makeFunction(name: fragment)
            spec.colorAttachments[0].pixelFormat = .bgra8Unorm
            if additive {
                let colour = spec.colorAttachments[0]!
                colour.isBlendingEnabled = true
                colour.destinationRGBBlendFactor = .one
                colour.writeMask = [.red, .green, .blue]
            }
            return try device.makeRenderPipelineState(descriptor: spec)
        }
        pipeline = try screen("visual")
        resonance = try screen("resonance")
        strata = try screen("strataContour", vertex: "strataVertex")
        bloom = try screen("bloom")
        wildfire = try screen("wildfire")
        riptide = try screen("riptide")
        rotor = try screen("rotor")
        gateway = try screen("gateway")
        beacons = try screen("beacons")
        delta = try screen("delta")
        lamps = try screen("lampLight", vertex: "lampVertex", additive: true)
        wires = try screen("sparkLight", vertex: "wireVertex", additive: true)
        orbit = try screen("orbit")
        slipstream = try screen("slipstream")
        lumen = try screen("lumen")
        vortex = try screen("vortex")
        motes = try screen("moteLight", vertex: "moteVertex", additive: true)

        let particles = MTLRenderPipelineDescriptor()
        particles.vertexFunction = library.makeFunction(name: "fireVertex")
        particles.fragmentFunction = library.makeFunction(name: "fireHeat")
        let density = particles.colorAttachments[0]!
        density.pixelFormat = .r16Float
        density.isBlendingEnabled = true
        density.destinationRGBBlendFactor = .one
        fireParticles = try device.makeRenderPipelineState(descriptor: particles)

        // Sculpt the fixed, front-facing surface once. The scene reuses its
        // normals and depth for dynamic reflections, refraction and rim light.
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba16Float,
            width: 1536, height: 1280, mipmapped: false)
        desc.usage = [.shaderWrite, .shaderRead]
        desc.storageMode = .private
        guard let texture = device.makeTexture(descriptor: desc),
              let kernel = library.makeFunction(name: "sculptResonance"),
              let command = queue.makeCommandBuffer(),
              let encoder = command.makeComputeCommandEncoder() else {
            throw NSError(domain: "Overtone", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not prepare Resonance."])
        }
        sculpture = texture
        let sculpt = try device.makeComputePipelineState(function: kernel)
        encoder.setComputePipelineState(sculpt)
        encoder.setTexture(texture, index: 0)
        encoder.dispatchThreadgroups(MTLSize(width: texture.width / 16, height: texture.height / 16, depth: 1),
                                     threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1))
        encoder.endEncoding()
        command.commit()
    }

    func encode(_ command: MTLCommandBuffer, pass: MTLRenderPassDescriptor,
                uniforms: Uniforms, input: Features) {
        guard let selection = SceneStyle(rawValue: Int(uniforms.viewport.w)) else {
            preconditionFailure("Invalid scene ID \(uniforms.viewport.w)")
        }
        let scene = selection.artwork
        let input = selection.isAmbient ? Self.silence : input
        var data = uniforms
        if scene != selection {
            // Give the shared shaders a slow drift in scale, twist and light.
            // No beat, transient, contraction or frequency data reaches them.
            let t = data.viewport.z
            data.viewport.w = Float(scene.id)
            data.sound = SIMD4(0.42 + 0.18*sin(0.39*t), 0.45 + 0.22*cos(0.31*t),
                               0.35 + 0.15*sin(0.53*t), 0)
            data.accents = .zero
            data.motion = .zero
        }
        if scene == .abstract {
            abstract.encode(command, pass: pass, uniforms: data, input: input)
            return
        }
        if scene == .wildfire {
            guard let target = pass.colorAttachments[0].texture,
                  encodeHeat(command, target: target, uniforms: &data, input: input) else {
                NSLog("Could not render Wildfire particles.")
                return
            }
        }
        guard let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { return }
        defer { encoder.endEncoding() }
        encoder.setFragmentBytes(&data, length: MemoryLayout<Uniforms>.stride, index: 0)
        switch scene {
        case .strata:
            encoder.setRenderPipelineState(strata)
            encoder.setVertexBytes(&data, length: MemoryLayout<Uniforms>.stride, index: 0)
            input.bands.withUnsafeBytes {
                encoder.setVertexBytes($0.baseAddress!, length: $0.count, index: 1)
            }
            var grid = SIMD2<UInt32>(512, 122)
            encoder.setVertexBytes(&grid, length: MemoryLayout<SIMD2<UInt32>>.stride, index: 2)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 2 * (Int(grid.x) + 1),
                                   instanceCount: Int(grid.y) + 1)
            return
        case .resonance:
            encoder.setRenderPipelineState(resonance)
            encoder.setFragmentTexture(sculpture, index: 0)
        case .bloom:
            encoder.setRenderPipelineState(bloom)
        case .wildfire:
            encoder.setRenderPipelineState(wildfire)
            encoder.setFragmentTexture(heat, index: 0)
        case .riptide:
            encoder.setRenderPipelineState(riptide)
        case .rotor:
            encoder.setRenderPipelineState(rotor)
        case .gateway:
            encoder.setRenderPipelineState(gateway)
        case .beacons:
            encoder.setRenderPipelineState(beacons)
        case .delta:
            encoder.setRenderPipelineState(delta)
        case .orbit:
            encoder.setRenderPipelineState(orbit)
        case .slipstream:
            encoder.setRenderPipelineState(slipstream)
        case .lumen:
            encoder.setRenderPipelineState(lumen)
        case .vortex:
            encoder.setRenderPipelineState(vortex)
        default: encoder.setRenderPipelineState(pipeline)
        }
        if !scene.isAmbient {
            input.bands.withUnsafeBytes { bytes in
                encoder.setFragmentBytes(bytes.baseAddress!, length: bytes.count, index: 1)
            }
        }
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        if scene == .lumen {
            encoder.setVertexBytes(&data, length: MemoryLayout<Uniforms>.stride, index: 0)
            encoder.setRenderPipelineState(motes)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: 640)
        } else if scene == .beacons || scene == .delta {
            encoder.setVertexBytes(&data, length: MemoryLayout<Uniforms>.stride, index: 0)
            input.bands.withUnsafeBytes {
                encoder.setVertexBytes($0.baseAddress!, length: $0.count, index: 1)
            }
            // Each Delta pair has twelve cube edges and six tetrahedron edges.
            encoder.setRenderPipelineState(scene == .beacons ? lamps : wires)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4,
                                   instanceCount: scene == .beacons ? 320 : 36 * 18)
        }
    }

    // Accumulate density before applying colour. The coarser mip levels
    // supply the glow without an additional full-size blur target.
    private func encodeHeat(_ command: MTLCommandBuffer, target: MTLTexture,
                            uniforms: inout Uniforms, input: Features) -> Bool {
        if heat?.width != target.width || heat?.height != target.height {
            let spec = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r16Float,
                width: target.width, height: target.height, mipmapped: true)
            spec.storageMode = .private
            spec.usage = [.renderTarget, .shaderRead]
            heat = device.makeTexture(descriptor: spec)
        }
        guard let heat else { return false }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = heat
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        guard let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { return false }
        encoder.setRenderPipelineState(fireParticles)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        input.bands.withUnsafeBytes {
            encoder.setVertexBytes($0.baseAddress!, length: $0.count, index: 1)
        }
        var count = UInt32(min(460800, max(90000, target.width * target.height / 2)))
        encoder.setVertexBytes(&count, length: MemoryLayout<UInt32>.stride, index: 2)
        encoder.drawPrimitives(type: .point, vertexStart: 0, vertexCount: Int(count))
        encoder.endEncoding()
        guard let blit = command.makeBlitCommandEncoder() else { return false }
        blit.generateMipmaps(for: heat)
        blit.endEncoding()
        return true
    }
}

// The knot crosses over itself. Keep depth testing local to Abstract so the
// full-screen scenes still need only their original colour attachment.
private final class AbstractRenderer {
    private let background, knot, strands, sparks: MTLRenderPipelineState
    private let opaqueDepth, lightDepth: MTLDepthStencilState
    private var depth: MTLTexture?

    init(device: MTLDevice, library: MTLLibrary) throws {
        func pipeline(_ vertex: String, _ fragment: String, additive: Bool = false) throws -> MTLRenderPipelineState {
            let spec = MTLRenderPipelineDescriptor()
            spec.vertexFunction = library.makeFunction(name: vertex)
            spec.fragmentFunction = library.makeFunction(name: fragment)
            spec.depthAttachmentPixelFormat = .depth32Float
            let colour = spec.colorAttachments[0]!
            colour.pixelFormat = .bgra8Unorm
            if additive {
                colour.isBlendingEnabled = true
                colour.destinationRGBBlendFactor = .one
                colour.writeMask = [.red, .green, .blue]
            }
            return try device.makeRenderPipelineState(descriptor: spec)
        }
        background = try pipeline("fullScreen", "abstractSky")
        knot = try pipeline("knotVertex", "knotSurface")
        strands = try pipeline("strandVertex", "sparkLight", additive: true)
        sparks = try pipeline("sparkVertex", "sparkLight", additive: true)
        let test = MTLDepthStencilDescriptor()
        test.depthCompareFunction = .less
        test.isDepthWriteEnabled = true
        let write = device.makeDepthStencilState(descriptor: test)
        test.isDepthWriteEnabled = false
        guard let write, let read = device.makeDepthStencilState(descriptor: test) else {
            throw NSError(domain: "Overtone", code: 3, userInfo: [NSLocalizedDescriptionKey: "Could not prepare Abstract."])
        }
        opaqueDepth = write
        lightDepth = read
    }

    func encode(_ command: MTLCommandBuffer, pass: MTLRenderPassDescriptor,
                uniforms: Uniforms, input: Features) {
        guard let target = pass.colorAttachments[0].texture else { return }
        if depth?.width != target.width || depth?.height != target.height {
            let spec = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .depth32Float,
                width: target.width, height: target.height, mipmapped: false)
            spec.storageMode = target.device.supportsFamily(.apple1) ? .memoryless : .private
            spec.usage = .renderTarget
            depth = target.device.makeTexture(descriptor: spec)
        }
        guard let depth else { return }
        pass.depthAttachment.texture = depth
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.clearDepth = 1
        pass.depthAttachment.storeAction = .dontCare
        let encoder = command.makeRenderCommandEncoder(descriptor: pass)
        pass.depthAttachment.texture = nil
        guard let encoder else { return }
        var data = uniforms
        encoder.setVertexBytes(&data, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.setFragmentBytes(&data, length: MemoryLayout<Uniforms>.stride, index: 0)
        input.bands.withUnsafeBytes {
            encoder.setVertexBytes($0.baseAddress!, length: $0.count, index: 1)
        }
        encoder.setRenderPipelineState(background)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.setRenderPipelineState(knot)
        encoder.setDepthStencilState(opaqueDepth)
        // Each instance joins two consecutive rings of the closed tube.
        var grid = SIMD2<UInt32>(640, 64)
        encoder.setVertexBytes(&grid, length: MemoryLayout<SIMD2<UInt32>>.stride, index: 2)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 2 * (Int(grid.y) + 1),
                               instanceCount: Int(grid.x))
        // Test against the solid knot, but allow overlapping lights to add.
        encoder.setDepthStencilState(lightDepth)
        encoder.setRenderPipelineState(strands)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 2 * (Int(grid.x) + 1),
                               instanceCount: 12)
        encoder.setRenderPipelineState(sparks)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: 2400)
        encoder.endEncoding()
    }
}
