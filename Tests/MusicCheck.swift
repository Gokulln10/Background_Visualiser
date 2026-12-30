import AVFoundation
import Foundation

/// Offline check for a local music file. Optional reference times allow
/// scoring real false positives when the annotation includes every attack.
@main enum MusicCheck {
    private struct BassReference {
        let rate: Int
        let highPass: Double
        let lowPass: Double
        var dc = 0.0, a = 0.0, b = 0.0, c = 0.0
        var sum = 0.0, count = 0, phase = 0
        var cells = [Double]()

        init(rate: Int) {
            self.rate = rate
            highPass = 1 - pow(1 - 0.0078, 24000 / Double(rate))
            lowPass = 1 - pow(1 - 0.043, 24000 / Double(rate))
        }

        mutating func push(_ sample: Double) {
            dc += highPass * (sample - dc)
            a += lowPass * (sample - dc - a)
            b += lowPass * (a - b)
            c += lowPass * (b - c)
            sum += c * c
            count += 1
            phase += 200
            if phase >= rate {
                cells.append(sum / Double(count))
                sum = 0
                count = 0
                phase -= rate
            }
        }

        // Offline, centred 25 ms RMS over 5 ms cells. A local maximum can
        // look ahead, unlike the causal tracker under test.
        func peaks(percentile: Double) -> [Int] {
            guard cells.count > 82 else { return [] }
            var rise = [Double]()
            var baseline = 0.0
            for i in cells.indices {
                let window = cells[max(0, i-2)...min(i+2, cells.count-1)]
                let energy = sqrt(window.reduce(0,+) / Double(window.count))
                rise.append(max(0, energy - baseline))
                baseline += 0.062 * (energy - baseline)
            }
            let threshold = rise.sorted()[Int(Double(rise.count) * percentile)]
            var result = [Int]()
            for i in 50..<(rise.count-32) where rise[i] >= threshold && rise[i] > 0 {
                if rise[i] == rise[(i-22)...(i+22)].max()!, i*5+2 - (result.last ?? -111) > 110 {
                    result.append(i*5+2)
                }
            }
            return result
        }
    }

    static func main() throws {
        var args = CommandLine.arguments
        var gain: Float = 1.5
        if let i = args.firstIndex(of: "--sensitivity") {
            guard i + 1 < args.count, let percent = Float(args[i + 1]), (25...250).contains(percent) else {
                print("Choose a sensitivity between 25 and 250 percent.")
                return
            }
            gain = percent / 100
            args.removeSubrange(i...i+1)
        }
        guard args.count == 2 || args.count == 3 else {
            print("Usage: music-check audio-file [--sensitivity percent] [--include-softer | --include-percussion | complete-attack-times-in-ms.txt]")
            return
        }
        let file = try AVAudioFile(forReading: URL(fileURLWithPath: args[1]),
                                   commonFormat: .pcmFormatFloat32, interleaved: false)
        let format = file.processingFormat
        let rate = Int(format.sampleRate.rounded())
        let channels = Int(format.channelCount)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!
        var reference = BassReference(rate: rate)
        let drums = args.count == 3 && args.last == "--include-percussion"
            ? PercussionReference(rate: rate) : nil
        // Match the 48 kHz comparison path for 24 kHz loopback samples.
        var tracker = BeatTracker(rate: rate == 24000 ? 48000 : rate)
        var previous: Float?
        var events = [Int]()
        func feed(_ value: Float) {
            if tracker.push(value, gain: gain) && tracker.beat.age == 0 {
                events.append(tracker.ticks)
            }
        }
        while file.framePosition < file.length {
            try file.read(into: buffer, frameCount: buffer.frameCapacity)
            guard buffer.frameLength > 0, let data = buffer.floatChannelData else { break }
            for i in 0..<Int(buffer.frameLength) {
                var x: Float = 0
                for ch in 0..<channels { x += data[ch][i] }
                x /= Float(channels)
                reference.push(Double(x))
                drums?.push(x)
                if rate == 24000 { feed(((previous ?? x) + x) / 2) }
                feed(x)
                previous = x
            }
        }

        let targets: [Int]
        let softer = args.count == 3 && args.last == "--include-softer"
        if args.count == 3 && !softer && drums == nil {
            let times = try String(contentsOfFile: args[2], encoding: .utf8)
            targets = try times.split(whereSeparator: { $0.isWhitespace }).map { field in
                guard let ms = Int(field), ms >= 0, ms <= tracker.ticks else {
                    throw NSError(domain: "MusicCheck", code: 1, userInfo: [
                        NSLocalizedDescriptionKey: "Expected a whole millisecond within the audio file at \(field)"
                    ])
                }
                return ms
            }.sorted()
        } else {
            let bass = reference.peaks(percentile: softer ? 0.85 : 0.95)
            targets = drums?.addingPeaks(to: bass) ?? bass
            print("Automatic reference with \(bass.count) bass peaks and \(targets.count - bass.count) additional broadband attacks. Unmatched events may be legitimate musical accents.")
        }

        // Match sorted events once each, even if labelled windows overlap.
        var event = 0, matched = 0, close = 0, closeMatched = 0
        var rapidUnmatched = 0
        func skipUnmatched() {
            if event > 0 && events[event] - events[event - 1] <= 210 { rapidUnmatched += 1 }
            event += 1
        }
        for (i, t) in targets.enumerated() {
            let paired = (i > 0 && t - targets[i-1] <= 210)
                || (i+1 < targets.count && targets[i+1] - t <= 210)
            if paired { close += 1 }
            while event < events.count && events[event] < t - 55 { skipUnmatched() }
            if event < events.count && events[event] <= t + 55 {
                matched += 1
                event += 1
                if paired { closeMatched += 1 }
            }
        }
        while event < events.count { skipUnmatched() }
        print("All \(matched)/\(targets.count), close \(closeMatched)/\(close), unmatched \(events.count - matched), rapid unmatched \(rapidUnmatched)")
    }
}
