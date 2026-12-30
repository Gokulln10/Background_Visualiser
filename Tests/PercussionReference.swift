import Accelerate
import Foundation

/// Offline, independent cross-check for the music checker. The live detector
/// never sees these FFTs, future samples or whole-passage percentiles.
final class PercussionReference {
    private let rate: Int
    private let n: Int
    private let fft: vDSP.FFT<DSPSplitComplex>
    private let window: [Float]
    private let edges: [Int]
    private var buffer = [Float]()
    private var flux = [Float]()
    private var previous = [[Float]]()
    private var start = 0

    init(rate: Int) {
        self.rate = rate
        let exponent = max(6, Int(log2(Double(rate) * 0.021).rounded()))
        let size = 1 << exponent
        n = size
        fft = vDSP.FFT(log2n: vDSP_Length(exponent), radix: .radix2, ofType: DSPSplitComplex.self)!
        window = vDSP.window(ofType: Float.self, usingSequence: .hanningNormalized, count: size, isHalfWindow: false)
        edges = [375, 750, 1500, 3000, 6000, 11000].map { min(size / 2, $0 * size / rate) }
    }

    func push(_ sample: Float) {
        buffer.append(sample)
        guard buffer.count == n else { return }
        let power = spectrum()
        var levels = [Float]()
        for (a, b) in zip(edges, edges.dropFirst()) {
            levels.append(sqrt(power[a..<b].reduce(0, +)) / Float(n))
        }
        // Use the fourth of five increases, so one narrow, loud instrument
        // cannot dominate the score. Compare with the frame 15 ms earlier.
        let changes = zip(levels, previous.first ?? levels).map { $0 - $1 }.sorted()
        flux.append(max(0, changes[1]))
        previous.append(levels)
        if previous.count > 3 { previous.removeFirst() }
        let next = flux.count * rate / 200
        buffer.removeFirst(next - start)
        start = next
    }

    private func spectrum() -> [Float] {
        let signal = vDSP.multiply(buffer, window)
        var real = [Float](repeating: 0, count: n / 2)
        var imaginary = real, outReal = real, outImaginary = real, power = real
        real.withUnsafeMutableBufferPointer { r in
            imaginary.withUnsafeMutableBufferPointer { i in
                outReal.withUnsafeMutableBufferPointer { a in
                    outImaginary.withUnsafeMutableBufferPointer { b in
                        var input = DSPSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!)
                        var output = DSPSplitComplex(realp: a.baseAddress!, imagp: b.baseAddress!)
                        signal.withUnsafeBufferPointer { buffer in
                            buffer.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: n/2) {
                                vDSP_ctoz($0, 2, &input, 1, vDSP_Length(n/2))
                            }
                        }
                        fft.forward(input: input, output: &output)
                        vDSP_zvmags(&output, 1, &power, 1, vDSP_Length(n/2))
                    }
                }
            }
        }
        return power
    }

    func addingPeaks(to bass: [Int]) -> [Int] {
        guard flux.count > 82 else { return bass }
        let threshold = max(0.005, flux.sorted()[flux.count * 99 / 100])
        var additions = [Int]()
        var index = 0
        for i in 50..<(flux.count - 32) where flux[i] >= threshold {
            let time = 5 * i + 500 * n / rate
            while index < bass.count && bass[index] < time - 110 { index += 1 }
            if index < bass.count && bass[index] <= time + 110 { continue }
            if time - (additions.last ?? -111) > 110 && flux[i] == flux[(i-22)...(i+22)].max()! {
                additions.append(time)
            }
        }
        return (bass + additions).sorted()
    }
}
