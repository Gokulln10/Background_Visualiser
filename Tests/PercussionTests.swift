import Foundation

/// Silent diagnostic signals with known onset times. There is always a missing
/// attack halfway through the run and 400 ms of quiet at the end.
@main
enum PercussionTests {
    enum Input {
        case noise, unison, alternating, sustainedBass, maskedDrum, click, tone(Float)
    }

    static func check(_ input: Input, rate: Int, gap: Int, soft: Float = 1) {
        let times: [Int]
        if case .maskedDrum = input {
            times = [250, 450, 650, 850, 1250, 1450]
        } else {
            times = [0,1,2,3,4,6,7,8,9,10].map { 240 + gap * $0 }
        }
        var tracker = BeatTracker(rate: rate)
        var events = [Int]()
        var seed: UInt32 = 712
        var low: Float = 0
        let alpha = 1 - exp(-2 * Float.pi * 900 / Float(rate))
        var index = -1
        for i in 0..<(times.last! + 400) * rate / 1000 {
            if index + 1 < times.count && i * 1000 >= times[index + 1] * rate { index += 1 }
            let t = Float(i) / Float(rate)
            let age = index >= 0 ? t - Float(times[index]) / 1000 : 1
            seed = 1664525 &* seed &+ 1013904223
            let noise = Float(seed) / Float(UInt32.max) * 2 - 1
            low += (noise - low) * alpha
            let scale: Float = index == 3 || index == 4 || index == 7 ? soft : 1
            let burst = (noise - low) * 0.50 * exp(-45 * age) * scale
            let body = sin(2 * .pi * 82 * t)
            let kick = body * 0.21 * exp(-33 * age)
            let sample: Float
            switch input {
            case .noise: sample = burst
            case .unison: sample = kick + burst
            case .alternating: sample = index.isMultiple(of: 2) ? kick : burst
            case .sustainedBass: sample = burst + 0.08 * body
            case .maskedDrum: sample = 0.70 * burst + 0.21 * body
            case .click: sample = age < 0.5 / Float(rate) ? 0.52 : 0
            case .tone(let hz): sample = 0.18 * sin(2 * .pi * hz * t) * exp(-35 * age)
            }
            // Ignore only the initial onset of the sustained bed.
            if tracker.push(sample, gain: 1.6), tracker.beat.age == 0, tracker.ticks > 100 {
                events.append(tracker.ticks)
            }
        }
        switch input {
        case .maskedDrum:
            // Even with the bass held loud, the third strike should establish
            // the rhythm. The missing 1050 ms strike must stay silent.
            precondition(times.dropFirst(2).allSatisfy { t in events.contains { abs($0 - t) < 36 } })
            precondition(events.allSatisfy { e in times.contains { abs(e - $0) < 36 } },
                         "Extra pulses during the masked drum sequence: \(events)")
        case .tone, .click:
            precondition(events.isEmpty, "False pulses for \(input) at \(rate) Hz: \(events)")
        default:
            precondition(events.count == times.count && zip(events, times).allSatisfy { abs($0 - $1) < 36 },
                         "Unexpected \(input) hits, \(gap) ms at \(rate) Hz: \(events)")
        }
    }

    static func main() {
        for rate in [44100, 48000, 96000] {
            for gap in [115, 145, 180, 240] {
                for input: Input in [.noise, .unison, .alternating, .sustainedBass] {
                    check(input, rate: rate, gap: gap)
                }
            }
            check(.click, rate: rate, gap: 160)
            for hz: Float in [800, 1250, 1700, 2100, 2800, 4300, 6000] {
                check(.tone(hz), rate: rate, gap: 160)
            }
        }
        print("PASS • 480 mixed attacks, no doubles or invented beats, 240 click and tonal distractors rejected")
        check(.noise, rate: 48000, gap: 155, soft: 0.40)
        check(.maskedDrum, rate: 48000, gap: 200)
        var rhythm = Rhythm()
        for t in [200, 445, 700, 950, 1200] { rhythm.observe(t) }
        precondition(rhythm.supports(1455) && rhythm.supports(1700) && rhythm.supports(1325))
        precondition(!rhythm.supports(1370) && !rhythm.supports(2200))
        rhythm.observe(2300)
        precondition(!rhythm.supports(2550))
        for t in [2460, 2620, 2780] { rhythm.observe(t) }
        precondition(rhythm.supports(2940) && !rhythm.supports(3030))
        print("PASS • quiet timed attacks, jitter, subdivisions, skipped hits, pause and tempo change")
    }
}
