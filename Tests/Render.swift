import AppKit
import MetalKit

@main
enum Render {
    static func main() throws {
        let pipeline = try ScenePipeline(url: URL(fileURLWithPath: "Resources/Visuals.metal"))
        let width = 800, height = 480
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm,
            width: width, height: height, mipmapped: false)
        desc.usage = .renderTarget
        desc.storageMode = .shared
        let target = pipeline.device.makeTexture(descriptor: desc)!
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = target
        pass.colorAttachments[0].storeAction = .store
        func draw(_ scene: SceneStyle, _ features: Features, time: Float,
                  palette: Palette, intensity: Float = 1) throws -> [UInt8] {
            let params = Uniforms(size: CGSize(width: width, height: height), time: time,
                                  scene: scene, palette: palette, input: features, intensity: intensity)
            let command = pipeline.queue.makeCommandBuffer()!
            pipeline.encode(command, pass: pass, uniforms: params, input: features)
            command.commit()
            command.waitUntilCompleted()
            if let error = command.error { throw error }
            var bytes = [UInt8](repeating: 0, count: width*height*4)
            target.getBytes(&bytes, bytesPerRow: width*4, from: MTLRegionMake2D(0,0,width,height), mipmapLevel: 0)
            return bytes
        }

        let palettes = Palette.all
        precondition(Set(palettes.map(\.id)).count == palettes.count, "Saved palette names must be unique")
        var paletteFrames = Set<[UInt8]>()
        for palette in palettes {
            precondition(palette.colors.count == 4, "\(palette.name) needs four colour stops")
            let frame = try draw(.silk, Features(), time: 2.5, palette: palette)
            let distinct = paletteFrames.insert(frame).inserted
            precondition(distinct, "\(palette.name) rendered the same as another palette")
        }

        let shortcuts = SceneStyle.allCases.map(\.shortcut)
        precondition(shortcuts.allSatisfy { $0.count == 1 && $0 == $0.lowercased() }
                     && Set(shortcuts).count == shortcuts.count && Set(shortcuts).isDisjoint(with: ["f", "p", " "]),
                     "Scene shortcuts must be unique single keys that do not mask player controls")
        func checkMotion(_ scene: SceneStyle, input: Features, reference: [UInt8]) throws {
            func movement(after dt: Float) throws -> Int {
                let frame = try draw(scene, input, time: 2.5 + dt, palette: .lunar)
                return stride(from: 1, to: frame.count, by: 4).reduce(0) {
                    $0 + abs(Int(frame[$1]) - Int(reference[$1]))
                }
            }
            let step = try movement(after: 1.0 / 60)
            let drift = try movement(after: 0.5)
            precondition(step > 0 && drift > 2*step && drift > width*height*3,
                         "\(scene.name) should move continuously")
        }

        precondition(SceneStyle.delta.advanced(by: 1) == .silk && SceneStyle.silk.advanced(by: -1) == .delta)
        precondition(SceneStyle.orbit.advanced(by: -1) == .ambientBloom && SceneStyle.ambientBloom.advanced(by: 1) == .orbit)
        precondition(SceneStyle.vortex.advanced(by: 1) == .ambientSilk)
        let variants = SceneStyle.ambient.filter { $0.artwork != $0 }
        precondition(variants.map(\.artwork) == [.silk, .abstract, .wildfire, .bloom])
        precondition(variants.allSatisfy { SceneStyle.reactive.contains($0.artwork) && $0.signaturePalette != nil })
        for scene in SceneStyle.ambient {
            let still = try draw(scene, Features(), time: 2.5, palette: .lunar)
            try checkMotion(scene, input: Features(), reference: still)
            var loud = Features()
            loud.bands = [Float](repeating: 1, count: Features.bandCount)
            loud.bass = 1; loud.mids = 1; loud.treble = 1
            loud.midHit = 1; loud.highHit = 1
            for age: Float in [0.02, 0.17] {
                loud.setKick(age: age, strength: 1)
                let frame = try draw(scene, loud, time: 2.5, palette: .lunar, intensity: 1.75)
                precondition(frame == still, "\(scene.name) must not respond to audio or intensity")
            }
            let recoloured = try draw(scene, Features(), time: 2.5, palette: .iris)
            precondition(recoloured != still, "\(scene.name) ignored the palette")
            print(scene.name, "moves in silence and ignores audio")
        }

        for scene in SceneStyle.reactive {
            // Freeze the clock so any differences come from the audio alone.
            let lunar = Palette.lunar
            let reference = try draw(scene, Features(), time: 2.5, palette: lunar)
            if [.resonance, .abstract, .strata, .bloom, .wildfire, .riptide,
                .rotor, .gateway, .beacons, .delta].contains(scene) {
                // Hold energy steady and move the active frequency bands.
                var notes = Features()
                notes.mids = 0.42
                notes.bands[10...18] = ArraySlice(repeating: 0.85, count: 9)
                let low = try draw(scene, notes, time: 2.5, palette: lunar)
                notes.bands.reverse()
                let high = try draw(scene, notes, time: 2.5, palette: lunar)
                let changed = stride(from: 1, to: high.count, by: 4).reduce(0) {
                    $0 + (abs(Int(low[$1]) - Int(high[$1])) > 8 ? 1 : 0)
                }
                precondition(changed > width*height/100, "\(scene.name) lost its frequency response")
                if [.riptide, .rotor, .gateway, .beacons, .delta].contains(scene) {
                    try checkMotion(scene, input: notes, reference: high)
                }
                let recoloured = try draw(scene, notes, time: 2.5, palette: .iris)
                precondition(recoloured != high, "\(scene.name) ignored the palette")
                let reset = try draw(scene, Features(), time: 2.5, palette: lunar)
                precondition(reset == reference, "\(scene.name) changed at rest")
            }
            // Isolate the kick envelope over a held chord. Measure lit pixels
            // above background before and after the initial expansion.
            func footprint(age: Float, strength: Float) throws -> Int {
                var f = Features()
                f.bass = 0.58; f.mids = 0.4; f.treble = 0.21
                f.bands = [Float](repeating: 0.44, count: Features.bandCount)
                f.setKick(age: age, strength: strength)
                let pixels = try draw(scene, f, time: 3, palette: lunar)
                return stride(from: 1, to: pixels.count, by: 4).reduce(0) {
                    $0 + (pixels[$1] > 90 ? 1 : 0)
                }
            }
            let expansion = try footprint(age: 0.024, strength: 0.88)
            let valley = try footprint(age: 0.17, strength: 0.88)
            let steady = try footprint(age: 0.41, strength: 0.88)
            print(scene.name, "bright pixels (hit, contraction, resting)", expansion, valley, steady)
            precondition(valley < steady && steady < expansion, "Missing contraction in \(scene.name)")
            for channel in 0..<3 {
                var accent = Features()
                switch channel {
                case 0:
                    accent.bass = 0.86; accent.beat = 1
                    accent.waveStrength = 0.85; accent.waveAge = 0.06
                case 1: accent.mids = 0.75; accent.midHit = 0.82
                default: accent.treble = 0.81; accent.highHit = 0.9
                }
                func change(_ intensity: Float) throws -> Int {
                    let image = try draw(scene, accent, time: 2.5, palette: lunar, intensity: intensity)
                    return stride(from: 1, to: image.count, by: 4).reduce(0) {
                        $0 + abs(Int(reference[$1]) - Int(image[$1]))
                    }
                }
                let subtle = try change(0.25)
                let strong = try change(1.5)
                precondition(strong > width*height && strong > subtle,
                             "Missing or flat reaction in \(scene.name), band \(channel)")
            }
        }

        for scene in SceneStyle.allCases {
            for live in [false, true] {
                var features = Features()
                if live && !scene.isAmbient {
                    features.bass = 0.78; features.mids = 0.46; features.treble = 0.38; features.beat = 0.54
                    features.midHit = 0.25; features.highHit = 0.19
                    features.waveAge = 0.065; features.waveStrength = 0.81
                    for i in features.bands.indices {
                        features.bands[i] = 0.45 + 0.25 * sin(Float(i)*0.4) + 0.12*cos(Float(i)*17)
                    }
                }
                let bytes = try draw(scene, features, time: live ? 7.8 : 0, palette: scene.signaturePalette ?? .iris)
                let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                    colorSpaceName: .deviceRGB, bytesPerRow: width*4, bitsPerPixel: 32)!
                let pixels = image.bitmapData!
                var brightness = 0
                for i in stride(from: 0, to: bytes.count, by: 4) {
                    precondition(bytes[i+3] == 255, "Unexpected transparency in \(scene.name)")
                    pixels[i] = bytes[i+2]; pixels[i+1] = bytes[i+1]; pixels[i+2] = bytes[i]; pixels[i+3] = bytes[i+3]
                    brightness += Int(bytes[i+1])
                }
                precondition(brightness > width*height && brightness < width*height*240)
                let path = "build/\(scene.id)\(live ? "live" : "idle").png"
                try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
                print(path)
            }
        }
    }
}
