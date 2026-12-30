import Foundation

@main
enum BufferTests {
    // Feeding callback-sized packets must yield the same timestamps and
    // strengths as evaluating the uninterrupted mono stream.
    static func packets(rate: Int) {
        let feed = BeatFeed(rate: rate)
        var direct = BeatTracker(rate: rate)
        let gain: Float = 1.5
        var elapsed = 0
        _ = feed.read(gain: gain)
        for i in 0..<160 {
            let frames = [32, 127, 512, 1024][i % 4]
            var stereo = [Float]()
            for sample in elapsed..<(elapsed + frames) {
                let t = Float(sample)/Float(rate)
                let kick = exp(-27 * t.truncatingRemainder(dividingBy: 0.16))
                let x = 0.21 * sin(2 * .pi * t * 85) * kick
                direct.push(x, gain: gain)
                stereo.append(x)
                stereo.append(-1)
            }
            elapsed += frames
            stereo.withUnsafeBufferPointer { feed.push($0.baseAddress!, count: frames, stride: 2) }
            let beat = feed.read(gain: gain)
            precondition(direct.ticks == elapsed * 1000 / rate)
            precondition(beat.age == direct.beat.age && beat.strength == direct.beat.strength)
        }
    }

    static func main() {
        for rate in [44100, 48000, 96000] { packets(rate: rate) }
        print("PASS • 1 ms detector across variable callback boundaries")
        for hop in [353, 384, 768] {
            var samples = [Float](repeating: 0, count: Analyser.size)
            let buffer = SampleWindow()
            var written = 0
            var consumed = 0
            for block in 0..<100 {
                let frames = [128, 256, 512, 1024][block % 4]
                let input: [Float] = (1...frames).flatMap { [Float(written + $0), Float(-1)] }
                input.withUnsafeBufferPointer {
                    buffer.push($0.baseAddress!, count: frames, stride: 2)
                }
                written += frames
                while buffer.read(into: &samples, hop: hop) {
                    consumed += hop
                    for i in samples.indices {
                        precondition(samples[i] == Float(max(0, consumed - samples.count + i + 1)))
                    }
                }
                precondition(written - consumed >= 0 && written - consumed < hop)
            }
            // A long stall should resume on the most recent eight windows.
            let burst = (1...20000).map(Float.init)
            burst.withUnsafeBufferPointer { buffer.push($0.baseAddress!, count: burst.count, stride: 1) }
            for i in 1...8 {
                precondition(buffer.read(into: &samples, hop: hop))
                precondition(samples.last == Float(burst.count - (8 - i) * hop))
            }
            precondition(!buffer.read(into: &samples, hop: hop))
        }
        print("PASS • overlapping windows, interleaved input, wraparound and bounded recovery")
    }
}
