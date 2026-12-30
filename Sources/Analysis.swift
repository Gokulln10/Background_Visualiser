import Accelerate

struct Features {
    static let bandCount = 64
    var bands = [Float](repeating: 0, count: bandCount)
    var bass: Float = 0
    var mids: Float = 0
    var treble: Float = 0
    var beat: Float = 0
    var contraction: Float = 0
    var midHit: Float = 0
    var highHit: Float = 0
    var waveAge: Float = 1
    var waveStrength: Float = 0
    var active: Bool { max(energy, beat, contraction, midHit, highHit, waveStrength) > 0.002 }

    // Integrate motion from the music so a sustained quiet passage crawls and
    // the scene accelerates through drum hits, vocal accents and cymbals.
    var speed: Float {
        1.25 * energy * (1 - 0.65 * contraction) + 2.45 * beat + 1.15 * midHit + 0.88 * highHit
    }

    var energy: Float { 0.46 * bass + 0.34 * mids + 0.2 * treble }
}

/// A kick holds briefly, releases quickly, then pulls the composition inward.
/// Use audio time for both live playback and the silent preview.
extension Features {
    mutating func setKick(age: Float, strength: Float) {
        func smooth(_ start: Float, _ end: Float) -> Float {
            let x = min(1, max(0, (age - start) / (end - start)))
            return x * x * (3 - 2 * x)
        }
        beat = strength * (1 - smooth(0.048, 0.124))
        contraction = strength * smooth(0.06, 0.135) * (1 - smooth(0.20, 0.37))
        waveAge = age
        waveStrength = strength * max(0, 1 - age / 0.275)
    }
}

/// Respond to fast rises in raw band magnitude. Comparing before gain and
/// compression keeps loud mixes from pinning the trigger above its threshold.
private struct Attack {
    private var recent: Float = 0
    private var elapsed: Float = 1
    private(set) var pulse: Float = 0

    mutating func update(_ value: Float, peak: Float, gain: Float, dt: Float,
                         interval: Float, decay: Float) {
        elapsed += dt
        pulse *= exp(-decay * dt)
        let rise = max(0, value - recent)
        let floor = 0.0008 + peak * 0.035 / gain
        let strong = rise > 0.19 * recent + floor
        if strong && elapsed >= interval {
            elapsed = 0
        }
        // Follow the first few frames of a rising transient to its actual peak.
        if strong && elapsed < 0.045 {
            let relative = rise / (value + floor)
            let level = min(1, value * gain / peak)
            let hit = min(1, 1.55 * relative) * level
            pulse = max(pulse, hit)
        }
        recent += (value - recent) * (1 - exp(-dt * 20))
    }
}

/// Consumes the most recent 2048 PCM samples in time order, at short, fixed intervals.
final class Analyser {
    static let size = 2048
    private let fft = vDSP.FFT(log2n: 11, radix: .radix2, ofType: DSPSplitComplex.self)!
    // Shift the Hann peak towards newer samples without reducing FFT resolution.
    private let window: [Float] = (0..<size).map { i in
        let x = Float(i) / Float(size)
        let phase = x < 0.74 ? x / 0.74 : (1 - x) / 0.26
        return 0.5 - 0.5 * cos(Float.pi * phase)
    }
    private var signal = [Float](repeating: 0, count: size)
    private var real = [Float](repeating: 0, count: size / 2)
    private var imag = [Float](repeating: 0, count: size / 2)
    private var outReal = [Float](repeating: 0, count: size / 2)
    private var outImag = [Float](repeating: 0, count: size / 2)
    private var power = [Float](repeating: 0, count: size / 2)
    private var result = Features()
    private var peak: Float = 0.09
    private var mid = Attack()
    private var high = Attack()

    private func transform(_ samples: [Float]) {
        vDSP.multiply(samples, window, result: &signal)
        real.withUnsafeMutableBufferPointer { r in
            imag.withUnsafeMutableBufferPointer { i in
                outReal.withUnsafeMutableBufferPointer { a in
                    outImag.withUnsafeMutableBufferPointer { b in
                        var input = DSPSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!)
                        var output = DSPSplitComplex(realp: a.baseAddress!, imagp: b.baseAddress!)
                        signal.withUnsafeBufferPointer { buffer in
                            buffer.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: Self.size/2) {
                                vDSP_ctoz($0, 2, &input, 1, vDSP_Length(Self.size/2))
                            }
                        }
                        fft.forward(input: input, output: &output)
                        output.imagp[0] = 0
                        vDSP_zvmags(&output, 1, &power, 1, vDSP_Length(Self.size/2))
                    }
                }
            }
        }
    }

    func update(_ samples: [Float], rate: Float, dt: Float, gain: Float) -> Features {
        transform(samples)
        let binHz = rate / Float(Self.size)
        func magnitude(_ lo: Float, _ hi: Float) -> Float {
            let first = max(1, min(power.count - 1, Int((lo / binHz).rounded())))
            let end = min(power.count, max(first + 1, Int((hi / binHz).rounded())))
            var sum: Float = 0
            for i in first..<end { sum += power[i] }
            return sqrt(sum) / Float(Self.size)
        }
        let low = magnitude(35, 180)
        let body = magnitude(180, 2400) * 1.25
        let air = magnitude(2400, 16000) * 2.3
        // Keep a reference to loud passages for several seconds. A quiet verse
        // should not swell to the same scale as the chorus during a long song.
        peak = max(0.09, peak * exp(-dt * 0.10), low, body, air)
        func level(_ x: Float) -> Float {
            let value = max(0, x - 0.00035) * gain / peak
            return 1 - exp(-1.65 * powf(value, 1.25))
        }
        func smooth(_ old: Float, _ new: Float) -> Float {
            new + (old - new) * exp(-dt * (new > old ? 122 : 17))
        }
        result.bass = smooth(result.bass, level(low))
        result.mids = smooth(result.mids, level(body))
        result.treble = smooth(result.treble, level(air))

        mid.update(body, peak: peak, gain: gain, dt: dt, interval: 0.095, decay: 15)
        high.update(air, peak: peak, gain: gain, dt: dt, interval: 0.065, decay: 22)
        result.midHit = mid.pulse
        result.highHit = high.pulse
        var start: Float = 35
        for i in result.bands.indices {
            let end = 35 * powf(450, Float(i + 1) / Float(Features.bandCount))
            let tilt = 1.05 + Float(i) * 0.058
            result.bands[i] = smooth(result.bands[i], level(magnitude(start, end) * tilt))
            start = end
        }
        return result
    }
}
