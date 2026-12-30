import AppKit
import MetalKit
import SwiftUI

enum Source { case off, preview, connecting, listening, ambient }
enum Panel { case scenes, appearance }

private extension SceneStyle {
    var paletteKey: String { signaturePalette == nil ? "palette" : "palette.\(id)" }
    var savedPalette: Palette {
        let saved = UserDefaults.standard.string(forKey: paletteKey)
        return Palette.all.first { $0.name == saved } ?? signaturePalette ?? .iris
    }
}

final class Player: ObservableObject {
    @Published private(set) var scene: SceneStyle {
        didSet {
            UserDefaults.standard.set(scene.id, forKey: "scene")
            if scene.paletteKey != oldValue.paletteKey { palette = scene.savedPalette }
        }
    }
    @Published var palette: Palette {
        didSet { UserDefaults.standard.set(palette.name, forKey: scene.paletteKey) }
    }
    @Published var sensitivity = UserDefaults.standard.object(forKey: "gain") as? Double ?? 1 {
        didSet { UserDefaults.standard.set(sensitivity, forKey: "gain") }
    }
    @Published var intensity = UserDefaults.standard.object(forKey: "intensity") as? Double ?? 1 {
        didSet { UserDefaults.standard.set(intensity, forKey: "intensity") }
    }
    @Published var ambientSpeed = UserDefaults.standard.object(forKey: "ambientSpeed") as? Double ?? 1 {
        didSet { UserDefaults.standard.set(ambientSpeed, forKey: "ambientSpeed") }
    }
    @Published private(set) var source = Source.off
    @Published private(set) var receiving = false
    @Published var notice: String?
    @Published var panel: Panel?
    @Published var controls = true
    @Published var fullScreen = false
    var hovering = false
    weak var window: NSWindow?
    private(set) var audio: SystemAudio?
    private var hide: Timer?
    private var noAudio: Timer?
    private let setup = DispatchQueue(label: "Overtone.audioSetup", qos: .userInitiated)
    private var checkTimer: Timer?
    @Published var checkResult: String?

    init() {
        let initial = SceneStyle(rawValue: UserDefaults.standard.integer(forKey: "scene")) ?? .silk
        scene = initial
        palette = initial.savedPalette
        if initial.isAmbient { source = .ambient }
    }

    func interact() {
        if !controls { controls = true }
        hide?.invalidate()
        guard source == .listening || source == .preview || source == .ambient || fullScreen else { return }
        hide = .scheduledTimer(withTimeInterval: 3.0, repeats: false) { [weak self] _ in
            guard let self, self.panel == nil, !self.hovering, self.notice == nil, self.checkResult == nil,
                  self.source != .connecting else { return }
            self.controls = false
        }
    }

    func select(_ next: SceneStyle) {
        if next.isAmbient != scene.isAmbient { stop() }
        scene = next
        if next.isAmbient { source = .ambient }
        panel = nil
        interact()
    }

    func advance(_ change: Int) {
        select(scene.advanced(by: change))
    }

    func togglePlayback() {
        if scene.isAmbient {
            source = source == .ambient ? .off : .ambient
            interact()
        } else {
            listen()
        }
    }

    func stop() {
        checkTimer?.invalidate()
        checkTimer = nil
        checkResult = nil
        noAudio?.invalidate()
        if let previous = audio { setup.async { previous.stop() } }
        audio = nil
        source = .off
        receiving = false
        notice = nil
        panel = nil
        interact()
    }

    func preview() {
        if scene.isAmbient { togglePlayback(); return }
        let start = source != .preview
        stop()
        if start { source = .preview }
        interact()
    }

    private func listen() {
        if source == .listening || source == .connecting { stop(); return }
        stop()
        let input = SystemAudio()
        audio = input
        source = .connecting
        setup.async { [weak self] in
            do {
                try input.start()
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.audio === input else { return }
                    self.source = .listening
                    self.interact()
                    self.noAudio = .scheduledTimer(withTimeInterval: 9, repeats: false) { [weak self] _ in
                        self?.notice = "No signal yet. Play audio on your Mac or check Overtone’s System Audio Recording permission."
                        self?.interact()
                    }
                }
            } catch {
                input.stop()
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.audio === input else { return }
                    self.stop()
                    self.notice = error.localizedDescription + " Check System Audio Recording permission and try again."
                }
            }
        }
    }

    func checkAudio() {
        guard !scene.isAmbient else { return }
        stop()
        listen()
        checkResult = "Checking Mac audio. Play something within 60 seconds."
        checkTimer = .scheduledTimer(withTimeInterval: 60, repeats: false) { [weak self] _ in
            self?.stop()
            self?.notice = "No signal detected. Audio check stopped. Check permission and play audio, then retry."
        }
    }

    func signal(_ active: Bool) {
        guard source == .listening, active != receiving else { return }
        receiving = active
        if active {
            noAudio?.invalidate()
            notice = nil
            if checkTimer != nil {
                stop()
                checkResult = "Signal detected. The audio check has stopped."
            }
        }
    }
}

final class VisualRenderer: NSObject, MTKViewDelegate {
    let pipeline: ScenePipeline
    let player: Player
    private var analyser = Analyser()
    private var samples = [Float](repeating: 0, count: Analyser.size)
    private var lastTime = CACurrentMediaTime()
    private var time: Float = 0
    private var ambientTime: Double = 0
    private var sampleAge: Float = 0
    private var features = Features()
    private var lastSource: Source = .off
    private var previewTime: Float = 0
    private var dirty = true

    init(_ pipeline: ScenePipeline, _ player: Player) {
        self.pipeline = pipeline
        self.player = player
    }

    func resize(_ view: MTKView) {
        let size = view.convertToBacking(view.bounds).size
        guard size.width > 0, size.height > 0 else { return }
        let scale = min(1, 2400 / max(size.width, size.height))
        let target = CGSize(width: round(size.width * scale), height: round(size.height * scale))
        if view.drawableSize != target { view.drawableSize = target }
        dirty = true
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { dirty = true }

    func draw(in view: MTKView) {
        let now = CACurrentMediaTime()
        let dt = min(0.08, max(0.001, Float(now-lastTime)))
        lastTime = now
        if player.source != lastSource {
            lastSource = player.source
            analyser = Analyser()
            samples = [Float](repeating: 0, count: Analyser.size)
            features = Features()
            previewTime = 0
            sampleAge = 0
            dirty = true
        }
        if player.scene.isAmbient {
            guard dirty || player.source == .ambient else { return }
            if player.source == .ambient { ambientTime += Double(dt) * player.ambientSpeed }
            render(in: view, time: Float(ambientTime), intensity: 1)
            return
        }

        let gain = Float(player.sensitivity)
        let wasMoving = features.active
        if player.source == .listening, let audio = player.audio {
            // Spectrum updates every 8 ms. The 1 ms detector runs in the audio callback.
            let hop = Int((audio.rate * 0.008).rounded())
            sampleAge += dt
            for _ in 0..<8 {
                guard audio.samples.read(into: &samples, hop: hop) else { break }
                sampleAge = 0
                features = analyser.update(samples, rate: audio.rate, dt: Float(hop) / audio.rate, gain: gain)
            }
            if sampleAge > 0.075 {
                samples.withUnsafeMutableBufferPointer { $0.update(repeating: 0) }
                features = analyser.update(samples, rate: audio.rate, dt: dt, gain: gain)
            }
            let kick = audio.beats.read(gain: gain)
            features.setKick(age: kick.age + sampleAge, strength: kick.strength)
            let active = features.energy > 0.004
            if player.receiving != active {
                DispatchQueue.main.async { [weak player] in player?.signal(active) }
            }
        } else if player.source == .preview {
            previewTime += dt
            // A quiet passage and a drop make the two controls easy to compare.
            let age = previewTime.truncatingRemainder(dividingBy: 0.5)
            let quiet = previewTime.truncatingRemainder(dividingBy: 8) >= 6
            let strength = min(1, gain * (quiet ? 0.13 : 0.94))
            features.setKick(age: age, strength: strength)
            let beat = features.beat
            features.bass = 0.15 * strength + 0.85 * beat
            features.midHit = exp(-15 * (age + 0.25).truncatingRemainder(dividingBy: 0.5)) * strength
            features.highHit = exp(-22 * age.truncatingRemainder(dividingBy: 0.125)) * strength
            features.mids = strength * (0.36 + 0.26*sin(4.1*previewTime)) + 0.38 * features.midHit
            features.treble = strength * (0.21 + 0.19*cos(11*previewTime)) + 0.55 * features.highHit
            for i in features.bands.indices {
                let phase = Float(i)*0.43 + previewTime*3
                let wave = 0.34 + 0.2*sin(phase) + 0.13*cos(phase*5.4)
                let accent = i < 18 ? beat : (i < 41 ? features.midHit : features.highHit)
                features.bands[i] = min(1, strength * wave + 0.45 * accent)
            }
        }

        let intensity = Float(player.intensity)
        let moving = features.active
        guard dirty || moving || wasMoving else { return }
        if moving { time += dt * features.speed * intensity }
        else { features = Features() }
        render(in: view, time: time, intensity: intensity)
    }

    private func render(in view: MTKView, time: Float, intensity: Float) {
        guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
              let command = pipeline.queue.makeCommandBuffer() else { return }
        let params = Uniforms(size: view.drawableSize, time: time, scene: player.scene,
                              palette: player.palette, input: features, intensity: intensity)
        pipeline.encode(command, pass: pass, uniforms: params, input: features)
        command.present(drawable)
        command.commit()
        dirty = false
    }
}

final class CanvasView: MTKView {
    override func layout() {
        super.layout()
        (delegate as? VisualRenderer)?.resize(self)
    }
    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        (delegate as? VisualRenderer)?.resize(self)
    }
}

struct VisualCanvas: NSViewRepresentable {
    let pipeline: ScenePipeline
    @ObservedObject var player: Player
    func makeCoordinator() -> VisualRenderer { VisualRenderer(pipeline, player) }

    func makeNSView(context: Context) -> CanvasView {
        let view = CanvasView(frame: .zero, device: pipeline.device)
        view.delegate = context.coordinator
        view.autoResizeDrawable = false
        view.preferredFramesPerSecond = 60
        return view
    }
    func updateNSView(_ view: CanvasView, context: Context) {
        context.coordinator.resize(view)
    }
}
