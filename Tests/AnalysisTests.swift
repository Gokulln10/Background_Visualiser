import Foundation

@main
enum AnalysisTests {

    // Eight short attacks over a sustained bass note and midrange tone.
    static func repeatedAttacks(gain: Float) {
        var tracker = BeatTracker(rate: 48000)
        var hits = [Int]()
        var pulses = [Float]()
        for i in 0..<192000 {
            let t = Float(i)/48000
            let local = t.truncatingRemainder(dividingBy: 0.5)
            let bass = (0.10 + 0.14 * exp(-local*24)) * sin(2 * .pi * 90 * t)
            let sample = bass + 0.1 * sin(2 * .pi * 750 * t)
            if tracker.push(sample, gain: gain) {
                if tracker.beat.age == 0 { hits.append(tracker.ticks) }
                var frame = Features()
                frame.setKick(age: tracker.beat.age, strength: tracker.beat.strength)
                pulses.append(frame.beat)
            }
        }
        precondition(hits.count == 8, "Unexpected kick times at \(gain)x: \(hits)")
        for (i, ms) in hits.enumerated() {
            precondition(pulses[ms...ms+40].max()! > min(0.37, gain*0.23))
            precondition(pulses[ms+150] == 0)
            precondition(abs(ms-500*i) <= 25, "Late or premature hit at \(ms) ms")
        }
    }

    static func denseKicks(rate: Int, spacing: Float, gain: Float) {
        var tracker = BeatTracker(rate: rate)
        var triggers = [Int]()
        var levels = [Float]()
        let count = 10
        let n = Int(Float(rate) * (spacing * Float(count) + 0.3))
        for i in 0..<n {
            let t = Float(i)/Float(rate)
            let pos = (t - 0.2) / spacing
            let age = (pos - floor(pos)) * spacing
            let amplitude: Float = Int(pos) % 2 == 0 ? 0.22 : 0.095
            let kick = pos >= 0 && pos < Float(count) ? amplitude * exp(-age * 31) : 0
            let sample = (0.105 + kick) * sin(2 * .pi * 83 * t) + 0.14 * sin(2 * .pi * 490 * t)
            if tracker.push(sample, gain: gain) {
                if tracker.beat.age == 0 && tracker.ticks > 140 { triggers.append(tracker.ticks) }
                levels.append(tracker.beat.strength)
            }
        }
        precondition(triggers.count == count, "Unexpected times at \(rate) / \(spacing): \(triggers)")
        for (index, ms) in triggers.enumerated() {
            precondition(abs(Float(ms) - (200 + spacing * 1000 * Float(index))) < 30)
            precondition(levels[ms...ms+40].max()! > 0.23)
        }
    }

    static func continuousTone(rate: Int) {
        for hz: Float in [23, 26, 30, 36, 55, 110, 440, 5800] {
            var tracker = BeatTracker(rate: rate)
            var hits = [Int]()
            for i in 0..<rate {
                let x = 0.2 * sin(2 * .pi * hz * Float(i) / Float(rate))
                if tracker.push(x, gain: 1.5) {
                    precondition(abs(Double(i+1) - Double(tracker.ticks) * Double(rate)/1000) < 1)
                    if tracker.beat.age == 0 { hits.append(tracker.ticks) }
                }
            }
            precondition(tracker.ticks == 1000)
            precondition(hits.allSatisfy { $0 < 30 }, "False attacks at \(hz) Hz: \(hits)")
        }
    }

    static func contraction() {
        var f = Features()
        f.setKick(age: 0.025, strength: 1)
        precondition(f.beat > 0.99 && f.contraction == 0)
        f.setKick(age: 0.155, strength: 1)
        precondition(f.beat == 0 && f.contraction > 0.99)
        f.setKick(age: 0.4, strength: 1)
        precondition(!f.active)
    }

    /// Every accent has a known time. Require a one-to-one match, excluding
    /// only the initial attack of the sustained bed before the first kick.
    static func maskedKicks(hz: Float, spacings: [Int] = [125, 145, 175, 195, 210, 230, 250, 275, 300, 325]) -> Int {
        var matches = 0
        for spacing in spacings {
            for ratio: Float in [0.25, 0.45, 0.6] {
                var tracker = BeatTracker(rate: 48000)
                var actual = [Int]()
                let expected = (0..<12).map { 200 + spacing * $0 }
                for i in 0..<(expected.last! + 160) * 48 {
                    let t = Float(i) / 48000
                    let ms = i / 48 - 200
                    var accent: Float = 0
                    if ms >= 0 && ms < spacing * 12 {
                        let amplitude: Float = (ms / spacing).isMultiple(of: 2) ? 0.255 : 0.255 * ratio
                        accent = amplitude * exp(-Float(ms % spacing) * 0.029)
                    }
                    let bass = (0.135 + accent) * sin(2 * .pi * t * hz)
                    let sample = bass + 0.08 * sin(2 * .pi * t * 220) + 0.1 * sin(2 * .pi * t * 2320)
                    if tracker.push(sample, gain: 1.5) && tracker.beat.age == 0 && tracker.ticks > 80 {
                        actual.append(tracker.ticks)
                    }
                }
                // The windows are disjoint, so one trigger cannot satisfy two targets.
                for target in expected {
                    let hits = actual.filter { abs($0 - target) < 36 }
                    precondition(hits.count <= 1, "Double trigger at \(target) ms on \(hz) Hz")
                    if !hits.isEmpty { matches += 1 }
                }
                precondition(actual.allSatisfy { hit in expected.contains { abs(hit - $0) < 36 } },
                             "Extra trigger at \(hz) Hz, \(spacing) ms, ratio \(ratio): \(actual)")
            }
        }
        return matches
    }

    // Test isolated pairs as well as runs. Reverse the accent order and
    // include equal hits so a detector cannot rely on a repeating pattern.
    static func isolatedPairs() {
        var total = 0
        for hz in stride(from: 45, through: 160, by: 5) {
            for spacing in [104, 112, 121, 130, 145, 160, 185, 205] {
                for ratio: Float in [0.28, 0.4, 0.55] {
                    let times = [250, 250 + spacing, 850, 850 + spacing, 1430, 1430 + spacing]
                    let accents: [Float] = [1, ratio, ratio, 1, 0.7, 0.7]
                    var tracker = BeatTracker(rate: 48000)
                    var events = [Int]()
                    var next = 0
                    for i in 0..<96000 {
                        let t = Float(i) / 48000
                        if next < times.count && i >= times[next] * 48 { next += 1 }
                        var amplitude: Float = 0
                        if next > 0 {
                            let age = t - Float(times[next - 1]) / 1000
                            amplitude = 0.235 * accents[next - 1] * exp(-27 * age)
                        }
                        let bass = (0.125 + amplitude) * sin(2 * .pi * Float(hz) * t + 0.8)
                        let x = bass + 0.075 * sin(2 * .pi * 267 * t) + 0.09 * sin(2 * .pi * 981 * t)
                        if tracker.push(x, gain: 1.5) && tracker.ticks > 80 && tracker.beat.age == 0 {
                            events.append(tracker.ticks)
                        }
                    }
                    precondition(events.count == times.count, "Unexpected events at \(hz) Hz, \(spacing) ms: \(events)")
                    for (actual, target) in zip(events, times) {
                        precondition(abs(actual - target) < 36, "Missed paired kick at \(target) ms")
                    }
                    total += times.count
                }
            }
        }
        print("PASS • \(total) attacks in isolated pairs, one trigger per attack")
    }

    // One pitch-swept kick over a neighbouring sustained note. The beating
    // between the tones can sound like a second attack as the kick decays.
    static func interferingTails() {
        var repeats = 0
        for offset in [3, 6, 9, 12, 15, 18, 21, 24, 27, 30, 40] {
            for hz in stride(from: 36, through: 156, by: 5) {
                for decay: Float in [7, 14, 28, 40] {
                    for gain: Float in [0.5, 1, 1.5, 2.5] {
                        var tracker = BeatTracker(rate: 48000)
                        var detected = false
                        for i in 0..<33600 {
                            let t = Float(i) / 48000
                            let age = max(0, t - 0.2)
                            let amplitude: Float = t >= 0.2 ? 0.28 * exp(-decay * age) : 0
                            let phase = Float(hz) * age + 1.8 * (1 - exp(-age * 55))
                            let kick = amplitude * sin(2 * .pi * phase)
                            let bed = 0.07 * sin(2 * .pi * Float(hz + offset) * t)
                            let sample = bed + kick + 0.055 * sin(2 * .pi * 680 * t)
                            if tracker.push(sample, gain: gain) && tracker.beat.age == 0 {
                                if (200...240).contains(tracker.ticks) { detected = true }
                                if tracker.ticks > 240 { repeats += 1 }
                            }
                        }
                        precondition(detected, "Missed the single kick at \(hz) Hz with offset \(offset)")
                    }
                }
            }
        }
        precondition(repeats <= 19, "Unwanted repeat count increased to \(repeats)")
        print("PASS • \(repeats) unwanted repeats across 4,400 single kicks over sustained notes")
    }

    static func slowSwell(frequencies: [Float], gain: Float) {
        for hz in frequencies {
            var tracker = BeatTracker(rate: 48000)
            for i in 0..<144000 {
                let t = Float(i) / 48000
                let x = (0.2 + 0.015 * sin(2 * .pi * t * 0.7)) * sin(2 * .pi * t * hz)
                if tracker.push(x, gain: gain) && tracker.ticks > 30 {
                    precondition(tracker.beat.age > 0, "Spurious trigger during slow swell at \(hz) Hz, gain \(gain)")
                }
            }
        }
    }

    // Two steady tones can beat against one another without any new
    // attacks. Count every trigger after half a second of settling.
    static func sustainedPairs() {
        var repeats = 0
        for offset in [3, 5, 8, 10, 12, 15, 18, 21, 24, 27, 30, 35, 40] {
            for hz in stride(from: 35, through: 155, by: 5) {
                for ratio: Float in [0.125, 0.25, 0.5, 1] {
                    var tracker = BeatTracker(rate: 48000)
                    for i in 0..<96000 {
                        let t = Float(i) / 48000
                        let a = 0.15 * sin(2 * Float.pi * Float(hz) * t)
                        let b = ratio * 0.15 * sin(2 * Float.pi * Float(hz + offset) * t)
                        if tracker.push(a + b, gain: 1.5) && tracker.ticks > 500 && tracker.beat.age == 0 {
                            repeats += 1
                        }
                    }
                }
            }
        }
        precondition(repeats == 0, "Unexpected pulses from sustained notes: \(repeats)")
        print("PASS • \(repeats) unwanted pulses on 1,300 sustained tone pairs")
    }

    // Change the phase of a slowly varying bass note so the weaker
    // follow-up can land on both rising and falling parts of its envelope.
    static func movingBassPairs() {
        var followUps = 0
        for hz in stride(from: 45, through: 155, by: 10) {
            for delay in stride(from: 155, through: 215, by: 10) {
                for amount: Float in [0.04, 0.055, 0.07, 0.085] {
                    for phase: Float in [0, 0.8, 1.6, 2.4] {
                        var tracker = BeatTracker(rate: 48000)
                        var first = false, second = false
                        for i in 0..<(500 + delay) * 48 {
                            let t = Float(i) / 48000
                            let a = t - 0.30
                            let b = a - Float(delay) / 1000
                            let bed = 0.12 + 0.014 * cos(2 * .pi * 4 * t + phase)
                            let kick = a >= 0 ? 0.25 * exp(-22 * a) : 0
                            let accent = b >= 0 ? amount * exp(-27 * b) : 0
                            let x = (bed + kick + accent) * sin(2 * .pi * Float(hz) * t + phase)
                            guard tracker.push(x, gain: 1.5), tracker.beat.age == 0,
                                  tracker.ticks > 100 else { continue }
                            let time = tracker.ticks - 300
                            if !first && abs(time) < 36 { first = true }
                            else if !second && abs(time - delay) < 36 { second = true }
                            else { preconditionFailure("Extra trigger at \(tracker.ticks) ms on \(hz) Hz") }
                        }
                        precondition(first, "Missed leading kick at \(hz) Hz")
                        if second { followUps += 1 }
                    }
                }
            }
        }
        precondition(followUps >= 1236, "Missed too many follow-ups on varying bass")
        print("PASS • \(followUps)/1344 soft follow-ups on varying bass, no extra triggers")
    }

    static func stress() {
        var total = 0
        var rapid = 0
        let closeSpacings = [100, 105, 110, 115, 120, 125, 135, 155, 185, 205]
        for hz in stride(from: 42, through: 162, by: 8) {
            let found = maskedKicks(hz: Float(hz))
            let close = maskedKicks(hz: Float(hz), spacings: closeSpacings)
            print("\(hz) Hz • \(found)/360, rapid \(close)/360")
            precondition(found >= 324, "Below 90% coverage at \(hz) Hz")
            total += found
            rapid += close
        }
        precondition(total * 100 >= 5760 * 99 && rapid * 100 >= 5760 * 99, "Below 99% coverage")
        print("PASS • \(total)/5760 masked kicks, no extra triggers")
        print("PASS • \(rapid)/5760 rapid kicks, no extra triggers")
        isolatedPairs()
        movingBassPairs()
        interferingTails()
        sustainedPairs()
        for gain: Float in [0.5, 1, 1.5, 2.5] {
            slowSwell(frequencies: (23...170).map { Float($0) }, gain: gain)
        }
        print("PASS • no retriggers on 148 slowly varying tones at four sensitivities")
    }

    static func main() {
        if CommandLine.arguments.contains("--stress") {
            stress()
            return
        }
        precondition(maskedKicks(hz: 66) == 360)
        print("PASS • 360 masked kicks, one trigger per hit at 125–325 ms spacing")
        slowSwell(frequencies: [23, 26, 30, 33, 36, 40, 50, 65, 75, 80, 110, 130, 150, 170], gain: 1.5)
        print("PASS • no retriggers during 14 slowly varying bass tones")
        contraction()
        for rate in [44100, 48000, 96000] {
            continuousTone(rate: rate)
            for spacing: Float in [0.100, 0.115, 0.125, 0.175, 0.32] {
                denseKicks(rate: rate, spacing: spacing, gain: 1.5)
            }
        }
        print("PASS • alternating strong and soft kicks, 100–320 ms spacing and contraction")
        for gain: Float in [0.5, 1, 1.5, 2.5] { repeatedAttacks(gain: gain) }
        print("PASS • 8/8 layered kicks at 50%, 100%, 150% and 250% sensitivity")
        let silence = [Float](repeating: 0, count: Analyser.size)
        for rate: Float in [44100, 48000, 96000] {
            for (index, hz) in [Float(90), 900, 6500].enumerated() {
                let analyser = Analyser()
                func frame(_ input: [Float]) -> Features {
                    analyser.update(input, rate: rate, dt: 1/60, gain: 1)
                }
                let tone = silence.indices.map { 0.25 * sin(2 * Float.pi * hz * Float($0) / rate) }
                precondition(frame(silence).energy == 0)
                let onset = frame(tone)
                let attacks = [onset.beat, onset.midHit, onset.highHit]
                if index > 0 { precondition(attacks[index] > 0.8 && attacks[index] == attacks.max()) }
                let first = [onset.bass, onset.mids, onset.treble]
                precondition(first[index] > 0.66)
                for _ in 0..<60 { _ = frame(tone) }
                let held = frame(tone)
                let levels = [held.bass, held.mids, held.treble]
                precondition(levels[index] > 0.75 && levels[index] == levels.max())
                precondition(max(held.beat, held.midHit, held.highHit) < 0.01)
                precondition(held.bands.max()! > 0.6)
                let quiet = tone.map { $0 * 0.10 }
                for _ in 0..<120 { _ = frame(quiet) }
                let soft = frame(quiet)
                precondition(soft.energy < held.energy * 0.25)
                let drop = frame(tone)
                precondition(drop.speed > 5 * soft.speed)
                for _ in 0..<60 { _ = frame(silence) }
                let end = frame(silence)
                precondition(!end.active)
                if index == 0 { precondition(frame(tone).bass > 0.6) }
            }
        }
        print("PASS • silence, bass/mids/treble, spectrum, onset, sustain, quiet passage, drop, decay and retrigger")
    }
}
