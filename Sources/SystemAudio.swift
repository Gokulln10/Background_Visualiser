import CoreAudio
import Foundation
import os

/// Single audio-thread writer, single display-thread reader. A busy reader
/// can delay publishing the snapshot, never the processing of input samples.
final class BeatFeed {
    private var tracker: BeatTracker
    private var gain: Float = 1
    private let state = OSAllocatedUnfairLock(initialState: (beat: Beat(), gain: Float(1)))

    init(rate: Int) { tracker = BeatTracker(rate: rate) }

    func push(_ data: UnsafePointer<Float>, count: Int, stride: Int) {
        for frame in 0..<count { tracker.push(data[frame * stride], gain: gain) }
        let beat = tracker.beat
        if let next = state.withLockIfAvailable({ snapshot in
            snapshot.beat = beat
            return snapshot.gain
        }) { gain = next }
    }

    func read(gain: Float) -> Beat {
        state.withLock { snapshot in
            snapshot.gain = gain
            return snapshot.beat
        }
    }
}

/// The spectrum uses a separate ring buffer to avoid running FFTs on the audio thread.
final class SampleWindow {
    private let lock = OSAllocatedUnfairLock()
    // Retain overlapping FFT windows when multiple audio callbacks arrive
    // between display frames. Bound catch-up work after a long UI stall.
    private var storage = [Float](repeating: 0, count: 16384)
    private var cursor = 0
    private var pending = 0

    func push(_ data: UnsafePointer<Float>, count: Int, stride: Int) {
        guard lock.lockIfAvailable() else { return }
        defer { lock.unlock() }
        for frame in max(0, count - storage.count)..<count {
            storage[cursor] = data[frame * stride]
            cursor = (cursor + 1) % storage.count
        }
        pending = min(pending + count, storage.count - Analyser.size)
    }

    func read(into samples: inout [Float], hop: Int) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard pending >= hop else { return false }
        pending = min(pending, 8 * hop) - hop
        let first = cursor + storage.count - pending - samples.count
        for i in samples.indices { samples[i] = storage[(first + i) % storage.count] }
        return true
    }
}

private struct AudioFailure: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

private func check(_ status: OSStatus, _ action: String) throws {
    guard status == noErr else {
        throw AudioFailure(message: "\(action) failed (Core Audio \(status)).")
    }
}

final class SystemAudio {
    let samples = SampleWindow()
    private(set) var beats = BeatFeed(rate: 48000)
    private(set) var rate: Float = 48000
    private var tap: AudioObjectID = 0
    private var device: AudioObjectID = 0
    private var callback: AudioDeviceIOProcID?

    func start() throws {
        let source = CATapDescription(monoGlobalTapButExcludeProcesses: [])
        source.name = "Overtone • System Audio"
        source.isPrivate = true
        source.muteBehavior = .unmuted
        try check(AudioHardwareCreateProcessTap(source, &tap), "Creating the system audio tap")

        let config: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Overtone",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceTapAutoStartKey: false,
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: source.uuid.uuidString,
                                              kAudioSubTapDriftCompensationKey: true]]
        ]
        try check(AudioHardwareCreateAggregateDevice(config as CFDictionary, &device),
                  "Creating the private input")
        var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreamFormat,
                                                 mScope: kAudioDevicePropertyScopeInput,
                                                 mElement: kAudioObjectPropertyElementMain)
        var format = AudioStreamBasicDescription()
        var bytes = UInt32(MemoryLayout.size(ofValue: format))
        try check(AudioObjectGetPropertyData(device, &address, 0, nil, &bytes, &format),
                  "Reading the audio format")
        guard format.mFormatID == kAudioFormatLinearPCM, format.mFormatFlags & kAudioFormatFlagIsFloat != 0,
              format.mBitsPerChannel == 32, format.mSampleRate > 0 else {
            throw AudioFailure(message: "Unsupported system audio format.")
        }
        rate = Float(format.mSampleRate)
        beats = BeatFeed(rate: Int(rate.rounded()))
        let input = samples, beatFeed = beats
        try check(AudioDeviceCreateIOProcIDWithBlock(&callback, device, nil) { _, list, _, _, _ in
            guard list.pointee.mNumberBuffers > 0 else { return }
            let buffer = list.pointee.mBuffers
            guard let data = buffer.mData, buffer.mNumberChannels > 0 else { return }
            let channels = Int(buffer.mNumberChannels)
            let pcm = data.assumingMemoryBound(to: Float.self)
            let frames = Int(buffer.mDataByteSize) / MemoryLayout<Float>.size / channels
            beatFeed.push(pcm, count: frames, stride: channels)
            input.push(pcm, count: frames, stride: channels)
        }, "Preparing system audio")
        try check(AudioDeviceStart(device, callback), "Starting system audio")
    }

    func stop() {
        if let callback {
            AudioDeviceStop(device, callback)
            AudioDeviceDestroyIOProcID(device, callback)
            self.callback = nil
        }
        if device != 0 { AudioHardwareDestroyAggregateDevice(device); device = 0 }
        if tap != 0 { AudioHardwareDestroyProcessTap(tap); tap = 0 }
    }

    deinit { stop() }
}
