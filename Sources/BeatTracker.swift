import Foundation

struct Beat {
    var age: Float = 1
    var strength: Float = 0
}

/// Called from the audio callback. The sample clock advances even if the GPU
/// stalls. A fractional accumulator alternates 44/45 samples at 44.1 kHz.
struct BeatTracker {
    let rate: Int
    private let highPass, lowPass: Float
    private var percussion: PercussionBands
    private var drum = Percussion()
    private var rhythm = Rhythm()
    private var rmsBackground: Float = 0
    private var rmsValley: Float = 0
    private var typicalRise: Float = 0
    private var phase = 0
    private var dc: Float = 0
    private var lp1: Float = 0
    private var lp2: Float = 0
    private var lp3: Float = 0
    private var power: Float = 0
    private var count = 0
    private var recent = [Float](repeating: 0, count: 32)
    private var cursor = 0
    private var background: Float = 0
    private var peakRise: Float = 0.012
    private var activity: Float = 0
    private var pendingUntil = 0
    private var pendingLevel: Float = 0
    private var pendingEvidence: Float = 0
    // Power of two for wrapping. The longest lookback is 498 audio ticks.
    private static let capacity = 512
    private var history = [Float](repeating: 0, count: capacity)
    private var recentHigh: Float = 0
    private var valley: Float = 0
    private var smoothedRise: Float = 0
    private var rmsPeak: Float = 0
    private var steadyTicks = 0
    private var crest: Float = 0
    private var dipped = false
    private var trend: Float = 0
    private var variation: Float = 0
    // Two adjacent 24 ms intervals of the filtered bass envelope.
    private static let span = 24
    private var armed = true
    private var previous: Float = 0
    private var lastAttack: Float = 0
    private var lastRebound = false
    private var lastInterval: Float = 1
    private(set) var beat = Beat()
    private(set) var ticks = 0

    init(rate: Int) {
        self.rate = rate
        percussion = PercussionBands(rate: rate)
        highPass = 1 - exp(-2 * Float.pi * 30 / Float(rate))
        lowPass = 1 - exp(-2 * Float.pi * 170 / Float(rate))
    }

    @discardableResult
    mutating func push(_ sample: Float, gain: Float) -> Bool {
        percussion.push(sample)
        dc += highPass * (sample - dc)
        lp1 += lowPass * (sample - dc - lp1)
        lp2 += lowPass * (lp1 - lp2)
        lp3 += lowPass * (lp2 - lp3)
        power += lp3 * lp3
        count += 1
        phase += 1000
        guard phase >= rate else { return false }
        phase -= rate
        ticks += 1
        recent[cursor] = power / Float(count)
        cursor = (cursor + 1) % recent.count
        let bands = percussion.finishTick(count: count)
        drum.update(power: bands.power, broadband: bands.broadband, tick: ticks, gain: gain)
        count = 0
        power = 0

        // Combine a tapered window that attenuates bass cycles with a shorter
        // window that keeps the leading edge of a kick in a dense mix.
        var tapered: Float = 0
        var fast: Float = 0
        var shortRMS: Float = 0
        for i in 0..<32 {
            let value = recent[(cursor + i) % 32]
            tapered += value * Float(min(i + 1, 32 - i))
            if i >= 7 { shortRMS += value }
            if i >= 9 { fast += value }
        }
        let energy = 0.70 * sqrt(tapered / 272) + 0.30 * sqrt(fast / 23)
        update(energy, shortRMS: sqrt(shortRMS / 25), gain: gain)
        return true
    }

    private func level(_ millisecondsAgo: Int) -> Float {
        history[(ticks - millisecondsAgo) & (Self.capacity - 1)]
    }

    // A soft kick can still be below the moving average after a loud one.
    // Look for a fresh climb after a quiet or gently falling interval.
    private func isRebound(energy: Float, prior: Float, jump: Float, floor: Float, shortGap: Bool) -> Bool {
        let fall = level(2 * Self.span) - prior
        // A falling, low-variation bass line can leave the next kick below
        // the moving average even after the usual short-gap window.
        let quietBed = beat.age < 0.24 && lastAttack > 0.55 * background && prior < 0.94 * background
            && variation < 0.006 * background && jump > 0.033 * background && fall < 0.12 * background
        guard beat.age < 0.320, peakRise > 0.012, lastAttack > 0.25 * background,
              prior > 0.75 * background, prior < 1.01 * background,
              fall > -0.035 * background, fall < 0.21 * background,
              variation < 0.015 * background, jump > 0.024 * background,
              energy - prior > floor + max((quietBed ? 0.075 : 0.087) * background, 8 * variation),
              energy > (quietBed ? 0.86 : (shortGap ? 0.90 : 1.045)) * background else { return false }

        // Matching endpoints alone can also occur on an oscillating tail.
        for offset in 1..<Self.span {
            let sample = level(2 * Self.span - offset)
            if sample < prior - 0.046 * background || sample > prior + 0.21 * background {
                return false
            }
        }
        return true
    }

    // Two sustained notes produce repeating rises in bass power without
    // fresh attacks. Compare 144 ms of the envelope with earlier cycles.
    // The first check covers cycles shorter than the 88 ms minimum hit gap.
    private func isRipple(subtleAttack: Bool, renewed: Bool) -> Bool {
        guard ticks > 240 else { return false }
        // Compare 36 samples. In a low-contrast passage, a smaller
        // deviation can be enough to distinguish a new transient.
        let tolerance: Float = renewed ? 1.04 : 1.15
        let deviation: Float = renewed ? 0.00004 : (subtleAttack ? 0.00016 : 0.00085)
        let limit = background * background * deviation * 36
        for lag in stride(from: 24, through: 86, by: 2) {
            var residual: Float = 0
            for offset in stride(from: 0, to: 144, by: 4) {
                let delta = level(offset) - level(offset + lag)
                residual += delta * delta
                if residual > limit { break }
            }
            if residual <= limit {
                return true
            }
        }
        // Slower interference can have the same period as real kicks.
        // Two steady tones exchange power symmetrically, so summing
        // measurements half a cycle apart cancels their modulation.
        // Use each period as soon as we have a full comparison window
        // after the initial 32 ms filter warm-up.
        let longest = min(170, ticks - 336 - 32)
        guard longest >= 36 else { return false }
        for halfPeriod in stride(from: 36, through: longest, by: 2) {
            var lo = Float.infinity, hi: Float = 0
            for offset in stride(from: 0, to: 336, by: 8) {
                let a = level(offset), b = level(offset + halfPeriod)
                let sum = a * a + b * b
                lo = min(lo, sum)
                hi = max(hi, sum)
                if hi > tolerance * lo { break }
            }
            if hi <= tolerance * lo { return true }
        }
        return false
    }

    private mutating func update(_ energy: Float, shortRMS: Float, gain: Float) {
        beat.age = min(1, beat.age + 0.001)
        history[ticks & (Self.capacity - 1)] = energy
        let rise = energy - background
        let floor = 0.0018 / gain
        // Track typical positive fluctuations separately from recent peaks.
        // A previous drop must not mask a train of smaller attacks.
        peakRise = max(0.004, rise, peakRise * 0.995)
        let boundedRise = min(max(rise, 0), 0.008 + 0.35 * background)
        activity += 0.006 * (boundedRise - activity)
        let noise = min(3.0 * activity + 0.0008, floor + 0.16 * background)
        let threshold = max(floor + 0.05 * background, floor + 0.70 * peakRise, noise)

        // Re-arm only after a dip. Closely spaced kicks need a stronger edge
        // than ordinary hits, so a sustained tail cannot retrigger by itself.
        if rise < 0.57 * threshold { armed = true }
        let shortGap = beat.age < 0.200
        // A dominant hit can follow a much weaker pickup. Allow an early
        // response after a dip, with a two-interval guard against chatter.
        let stronger = rise > max(1.35 * lastAttack, 0.16 * background)
        let distinct = stronger || rise > max(0.22 * background, 1.18 * threshold)
        let jump = energy - trend
        let prior = level(Self.span)
        let rebound = armed && energy > previous &&
            isRebound(energy: energy, prior: prior, jump: jump, floor: floor, shortGap: shortGap)

        // In a dense mix the gap between two peaks can stay above the
        // ordinary re-arm threshold. Track the shape of the rise instead.
        // A new peak needs a real dip, a renewed climb, and a level close
        // to the recent maximum. A sustained crescendo alone cannot fire it.
        recentHigh = max(energy, recentHigh * 0.99935)
        smoothedRise += 0.20 * (rise - smoothedRise)
        if !dipped {
            crest = max(crest, smoothedRise)
            dipped = smoothedRise < 0.86 * crest
            valley = smoothedRise
        } else {
            valley = min(valley, smoothedRise)
        }
        let clearDip = valley < -0.32 * background
            || (lastAttack < 0.25 * background && valley < -0.05 * background)
        let secondPeak = dipped && smoothedRise > floor + 0.115 * background && smoothedRise > 0.77 * peakRise
            && valley < 0.76 * smoothedRise && energy > 0.99 * recentHigh
            && jump > 0.022 * background && beat.age > 0.115 && beat.age < 0.23
            && (smoothedRise >= 0.96 * threshold || clearDip)
            && (beat.age >= 0.14 || smoothedRise > 0.45 * background)
        // Confirm modest rises against the smoothed envelope. Pass sharp
        // transients through immediately, even after a drop in volume.
        let salient = !shortGap || energy > 0.82 * recentHigh || rise > 0.35 * background
        // A short, sharp pickup after a gap can peak before the smoothed
        // signal catches up. Require extra evidence in the 25 ms window.
        let pickup = beat.age > 0.34 && peakRise < 0.30 * background && variation < 0.015 * background
            && shortRMS > 1.25 * background && smoothedRise > 0.78 * threshold
        let ordinary = rise >= threshold && (!shortGap || distinct) && salient
            && (smoothedRise > threshold * 0.90 || rise > 0.32 * background || jump > 0.13 * background || pickup)

        // An ambiguous rebound competing with other bass notes must
        // persist for six audio ticks. Faster pairs bypass this check.
        let evidence = max(rise, 1.4 * jump)
        let waitForConfirmation = rebound && beat.age > 0.16 && !ordinary && !secondPeak
        if waitForConfirmation && pendingUntil == 0 {
            pendingUntil = ticks + 6
            pendingLevel = energy
            pendingEvidence = evidence
        }
        let confirmed = ticks == pendingUntil && energy > 0.97 * pendingLevel
        if ticks >= pendingUntil { pendingUntil = 0 }
        let verified = (rebound && !waitForConfirmation) || confirmed

        let early = distinct && rise > 1.23 * threshold
            && (prior < 1.04 * background || rise > 0.80 * lastAttack)
        // Relax the two-interval guard only for a verified rebound or the
        // strong accent immediately following one. Keep the 88 ms minimum.
        let rapidPair = verified || (early && lastRebound)
        let recovered = beat.age >= 0.088 && (beat.age >= 0.108 || early || verified)
            && beat.age + lastInterval >= (rapidPair ? 0.190 : 0.216)

        // After 400 ms of low contrast, look for a new 25 ms RMS peak.
        // Require the tapered envelope to be climbing at the same time.
        rmsPeak = max(rmsPeak * 0.99975, shortRMS)
        if peakRise < 0.155 * background {
            steadyTicks = min(400, steadyTicks + 1)
        } else {
            steadyTicks = 0
        }
        let subtleAttack = steadyTicks >= 400 && shortRMS > 1.125 * background + floor
            && shortRMS >= rmsPeak && rise > 0.025 * background
            && jump > 0.024 * background && beat.age > 0.135 && variation > 0.009 * background
        // After a loud kick, allow an attack masked by the earlier peak
        // if both windows have climbed well above a local trough.
        let localAttack = armed && beat.age > 0.15 && beat.age < 0.215
            && lastAttack > 0.55 * background && prior < 0.91 * background
            && energy > 1.15 * background + floor && shortRMS > 1.17 * background
            && smoothedRise > 0.11 * background && jump > 0.10 * background
            && rise > 0.30 * peakRise && peakRise > 0.40 * background && peakRise < 0.70 * background
            && abs(shortRMS - energy) < 0.07 * background && variation < 0.016 * background
        let attack = localAttack || subtleAttack || secondPeak || (armed && (ordinary || verified))

        // Compare the short window against its own recent level. In a dense
        // mix, an unusually large rise can hide below the last kick's peak.
        let rmsRise = shortRMS - rmsBackground
        rmsBackground += 0.0125 * rmsRise
        typicalRise += 0.0012 * (max(0, rmsRise) - typicalRise)

        rmsValley = min(rmsValley, rmsRise)

        // In a percussive mix, suppress weak bass fluctuations between hits.
        // A nearby drum edge or a repeated interval lowers that floor. Keep
        // the original low-level bass path when the upper bands stay quiet.
        let recentDrum = drum.age <= 48
        let inTime = (recentDrum || rmsRise > 0.07 * background) && rhythm.supports(ticks)
        let supported = recentDrum || inTime
        let lowContrast = typicalRise < 0.053 * background && variation < 0.014 * background
        let minimum = max(0.020 / gain, rmsPeak * (supported || lowContrast ? 0.088 : 0.16))
        let tail = beat.age < 0.145 && !supported && drum.inMix
        let audible = !drum.inMix || max(rmsRise, rise) >= (tail ? 1.18 * minimum : minimum) || (verified && recentDrum)
        let bass = attack && recovered && (energy > previous || confirmed) && audible

        // Recover a quieter second peak only after a dip and a renewed climb
        // in both bass measurements. Continue checking for sustained tones.
        let contrast: Float = supported ? 2.45 : 2.6
        let renewed = drum.inMix && lowContrast && armed && beat.age >= 0.110 && beat.age + lastInterval >= 0.216
            && rmsRise > max(contrast * typicalRise, 0.089 * background, minimum)
            && rise > 0.032 * background && jump > -0.008 * background && shortRMS > 0.87 * rmsPeak
            && rmsValley < 0
        let bassHit = (bass || renewed) && !isRipple(subtleAttack: subtleAttack, renewed: renewed)

        // A distinct broadband strike can carry a beat without a bass rise.
        // Both paths share one clock and one lockout, so a drum and its
        // slower bass component cannot start separate overlapping pulses.
        let percussionHit = drum.age < 7 && drum.confidence > (inTime ? 1.30 : 2.20)
            && drum.level * gain > (inTime ? 0.040 : 0.060)
            && (background < 0.016 || drum.level > 0.8 * background)
            && beat.age >= 0.105 && beat.age + lastInterval >= 0.212
        // When sustained bass masks a regular drum strike, give the bass
        // path 27 ms to claim it first. Never synthesize the next strike.
        let timedDrum = drum.regular && drum.age == 27 && drum.level * gain > 0.065
        // A mixed hit can have a second peak about 90 ms later. Require
        // both bass windows to show a strong new rise to fire that early.
        let strongBass = bassHit && min(rise, rmsRise) > 0.30 * background
        let separated = !drum.inMix || beat.age >= 0.111 || strongBass
        if separated && (bassHit || percussionHit || timedDrum) {
            rmsValley = rmsRise
            rhythm.observe(ticks)
            pendingUntil = 0
            crest = smoothedRise
            dipped = false
            lastRebound = verified
            lastInterval = beat.age
            lastAttack = 0
            let accent = recentDrum ? min(0.85, 8 * drum.level * gain) : 0
            beat = Beat(age: 0, strength: accent)
            armed = false
        }
        let strength = confirmed ? max(evidence, pendingEvidence) : evidence
        if beat.age < 0.046 && strength > 0 {
            lastAttack = max(lastAttack, rise)
            let contrast = min(1, 1.1 * powf(strength / peakRise, 0.84))
            let level = min(1, energy * gain / 0.061)
            beat.strength = max(beat.strength, contrast * sqrt(level))
        }
        trend += (energy - trend) * 0.075
        variation += (abs(energy - previous) - variation) * 0.035
        previous = energy
        background += rise * 0.0125
    }
}
