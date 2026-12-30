import Foundation

/// Three short band measurements on the same sample clock as the bass tracker.
/// One high pass before the resonators keeps low notes out of all three bands.
struct PercussionBands {
    private let highPass: Float
    private let toneTolerance: Float
    private var previous: Float = 0
    private var earlier: Float = 0
    private var xx: Float = 0
    private var xy: Float = 0
    private var yy: Float = 0
    private var low: Float = 0
    private let b, a1, a2: SIMD3<Float>
    private var z1 = SIMD3<Float>.zero
    private var z2 = SIMD3<Float>.zero
    private var sum = SIMD3<Float>.zero

    init(rate: Int) {
        toneTolerance = min(0.02, 0.0008 * pow(48000 / Float(rate), 4))
        highPass = 1 - exp(-2 * Float.pi * 430 / Float(rate))
        var b = SIMD3<Float>(), a1 = b, a2 = b
        let frequencies = SIMD3<Float>(830, 2550, 6500)
        for i in 0..<3 {
            // Constant peak gain bandpasses, Q = 1.2.
            let w = 2 * Float.pi * min(frequencies[i] / Float(rate), 0.42)
            let alpha = sin(w) / 2.4
            b[i] = alpha / (1 + alpha)
            a1[i] = -2 * cos(w) / (1 + alpha)
            a2[i] = (1 - alpha) / (1 + alpha)
        }
        self.b = b
        self.a1 = a1
        self.a2 = a2
    }

    mutating func push(_ sample: Float) {
        low += highPass * (sample - low)
        // For one sinusoid the second difference is proportional to the
        // middle sample. Fit this relation over one tick to reject a single
        // pitched note that leaks into all three overlapping filters.
        let x = sample - low
        let difference = x - 2 * previous + earlier
        xx += previous * previous
        xy += previous * difference
        yy += difference * difference
        earlier = previous
        previous = x
        let input = b * x
        let y = input + z1
        z1 = z2 - a1 * y
        z2 = -input - a2 * y
        sum += y * y
    }

    mutating func finishTick(count: Int) -> (power: SIMD3<Float>, broadband: Bool) {
        defer {
            sum = .zero
            xx = 0
            xy = 0
            yy = 0
        }
        // Keep tracking the level of tonal sounds so that the first noisy
        // tick after a held note does not look like a jump from silence.
        return (sum / Float(count), xx * yy - xy * xy > toneTolerance * xx * xx)
    }
}

/// A transient needs simultaneous increases across separated bands. Store the
/// leading edge briefly, since the bass envelope lags the brighter attack.
struct Percussion {
    private var fast = SIMD3<Float>.zero
    private var average = SIMD3<Float>.zero
    private var previous = [SIMD3<Float>](repeating: .zero, count: 8)
    private(set) var inMix = false
    private var above = 0
    private var onset = -10000
    private var strikes = [Int](repeating: -5000, count: 16)
    private var nextStrike = 0
    private(set) var regular = false
    private(set) var confidence: Float = 0
    private(set) var level: Float = 0
    private(set) var age = 10000

    mutating func update(power: SIMD3<Float>, broadband: Bool, tick: Int, gain: Float) {
        fast += (power - fast) * 0.30
        let rms = fast.squareRoot()
        let prior = previous[tick & 7]
        previous[tick & 7] = rms
        let noise: Float = 0.0045 / gain
        let growth = (rms - average) / (average + noise)
        let edge = (rms - prior) / (prior + noise)
        average += (rms - average) * 0.016

        // A narrow-band note or lone treble tick should not get a full pulse.
        let novelty = min(growth.x, growth.y, growth.z, edge.x, edge.y, edge.z)
        let volume = (rms.x + rms.y + rms.z) / 3
        let balanced = rms.min() > 0.20 * rms.max()
        // An isolated click can ring in the smoothed power for several ms.
        // Require new energy in each millisecond of the attack itself.
        let persistent = power.z > 0.28 * fast.z && power.y > 0.19 * fast.y
        if broadband && persistent && novelty > 0.36 && volume > 3 * noise && balanced {
            above += 1
        } else {
            above = 0
        }
        if above == 3 && tick - onset >= 65 {
            onset = tick
            regular = false
            confidence = 0
            level = 0
        }
        age = tick - onset
        // Ignore filter startup for context. Forget percussion after a break.
        inMix = onset > 60 && age < 3000
        if age < 7 && above >= 3 {
            confidence = max(confidence, novelty)
            level = max(level, volume)
        }

        // Check only once, when the attack measurement has settled. Search
        // for two previous strikes one and two periods back, tolerating
        // intervening hits and up to 12 ms of variation between intervals.
        if age == 6 && confidence > 1.20 {
            for earlier in strikes {
                let gap = tick - earlier
                guard (110...900).contains(gap) else { continue }
                if strikes.contains(where: { abs(earlier - gap - $0) <= 12 }) {
                    regular = true
                    break
                }
            }
            strikes[nextStrike] = tick
            nextStrike = (nextStrike + 1) % strikes.count
        }
    }
}

/// Learn repeated intervals from actual hits, allowing jitter, a skipped beat,
/// or a subdivision. Timing can support a candidate but never emits a beat.
struct Rhythm {
    private var last = -2000
    private var gaps = [Int](repeating: 0, count: 6)
    private var count = 0

    mutating func observe(_ tick: Int) {
        let gap = tick - last
        last = tick
        if gap > 900 {
            count = 0
            return
        }
        gaps[count % gaps.count] = gap
        count += 1
    }

    func supports(_ tick: Int) -> Bool {
        let gap = tick - last
        guard count >= 2, (88...900).contains(gap) else { return false }
        var votes = 0
        for i in 0..<min(count, gaps.count) {
            let past = gaps[(count - i - 1) % gaps.count]
            let tolerance = min(26, max(13, past / 12))
            if abs(gap - past) <= tolerance {
                votes += 2
            } else if abs(2 * gap - past) <= tolerance || abs(gap - 2 * past) <= tolerance {
                votes += 1
            }
            if votes >= 4 { return true }
        }
        return false
    }
}
