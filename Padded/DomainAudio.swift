import AppKit
import AVFoundation
import ScreenCaptureKit
import os

// Local wire format: 48 kHz interleaved stereo Float32, native byte order.
// Drop old samples on congestion instead of building up latency during a paste.
final class AudioSamples: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    static let maxFrames = 4800
    static let bytesPerFrame = 2 * MemoryLayout<Float>.size
    private let pending = OSAllocatedUnfairLock<Data?>(initialState: Data())

    func append(_ bytes: Data) {
        let limit = Self.maxFrames * Self.bytesPerFrame
        pending.withLock { buffer in
            guard let count = buffer?.count else { return }
            if count + bytes.count > limit { buffer?.removeFirst(min(count, count + bytes.count - limit)) }
            buffer?.append(bytes.suffix(limit))
        }
    }

    func take() -> Data? {
        pending.withLock { buffer in
            guard let bytes = buffer else { return nil }
            buffer = Data()
            return bytes
        }
    }

    func fail() { pending.withLock { $0 = nil } }
    func stream(_ stream: SCStream, didStopWithError error: Error) { fail() }

    func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio, sample.isValid, sample.dataReadiness == .ready else { return }
        guard let format = sample.formatDescription?.audioStreamBasicDescription,
              format.mFormatID == kAudioFormatLinearPCM, format.mSampleRate == 48000,
              format.mChannelsPerFrame == 2, format.mBitsPerChannel == 32,
              format.mFormatFlags & kAudioFormatFlagIsFloat != 0,
              (1...48000).contains(sample.numSamples) else { fail(); return }
        do {
            try sample.withAudioBufferList { buffers, _ in
                let frames = sample.numSamples
                guard buffers.count == 1 || buffers.count == 2,
                      buffers.allSatisfy({ $0.mData != nil && $0.mNumberChannels == 2 / buffers.count &&
                          $0.mDataByteSize >= frames * Self.bytesPerFrame / buffers.count }) else {
                    fail(); return
                }
                if buffers.count == 1 {
                    append(Data(bytes: buffers[0].mData!, count: frames * Self.bytesPerFrame))
                } else {
                    let left = buffers[0].mData!.assumingMemoryBound(to: Float.self)
                    let right = buffers[1].mData!.assumingMemoryBound(to: Float.self)
                    var stereo = [Float](repeating: 0, count: frames * 2)
                    for i in 0..<frames {
                        stereo[2*i] = left[i]
                        stereo[2*i+1] = right[i]
                    }
                    append(stereo.withUnsafeBytes { Data($0) })
                }
            }
        } catch { fail() }
    }
}

@MainActor
final class DomainAudio {
    enum Failure: UInt8, Error {
        case denied = 1, noApplications, startup, stream

        var message: String {
            switch self {
            case .denied: "V doméně povol Padded záznam obrazovky a systémového zvuku. Použij nabídku Oprávnění zvuku v doméně…"
            case .noApplications: "V doméně není dostupný displej nebo aplikace pro záznam zvuku."
            case .startup: "ScreenCaptureKit v doméně nedokázal spustit záznam zvuku."
            case .stream: "Doména přestala dodávat zvuk nebo poslala nepodporovaný formát."
            }
        }
    }

    private(set) var failure = Failure.stream
    private var samples: AudioSamples?
    private var capture: Task<Void, Never>?

    static func allowed(_ pid: pid_t, running: Set<pid_t>, agent: pid_t, uid: uid_t,
                        owner: (pid_t) -> uid_t?) -> Bool {
        pid > 0 && pid != agent && running.contains(pid) && owner(pid) == uid
    }

    private static func owner(_ pid: pid_t) -> uid_t? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { return nil }
        return info.pbi_uid
    }

    private static func filter(_ running: Set<pid_t>) async throws -> SCContentFilter {
        let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: false)
        try Task.checkCancellation()
        let apps = content.applications.filter {
            allowed($0.processID, running: running, agent: getpid(), uid: geteuid(), owner: owner)
        }
        guard let display = content.displays.first, !apps.isEmpty else { throw Failure.noApplications }
        return SCContentFilter(display: display, including: apps, exceptingWindows: [])
    }

    func read() -> Data? {
        if let samples { return samples.take() }
        let output = AudioSamples()
        failure = .stream
        samples = output
        // A system permission prompt must not stall clipboard replies.
        capture = Task { [weak self] in
            do {
                var running = Set(NSWorkspace.shared.runningApplications.map(\.processIdentifier))
                let filter = try await Self.filter(running)
                let config = SCStreamConfiguration()
                config.capturesAudio = true
                config.excludesCurrentProcessAudio = true
                config.sampleRate = 48000
                config.channelCount = 2
                config.width = 16
                config.height = 16
                config.minimumFrameInterval = CMTime(value: 1, timescale: 1)
                let stream = SCStream(filter: filter, configuration: config, delegate: output)
                try stream.addStreamOutput(output, type: .audio,
                                           sampleHandlerQueue: DispatchQueue(label: "cz.poboril.padded.audio"))
                try await stream.startCapture()
                do {
                    while !Task.isCancelled {
                        try await Task.sleep(for: .seconds(2))
                        let current = Set(NSWorkspace.shared.runningApplications.map(\.processIdentifier))
                        guard current != running else { continue }
                        try await stream.updateContentFilter(Self.filter(current))
                        running = current
                    }
                } catch {
                    if !Task.isCancelled { output.fail() }
                }
                try? await stream.stopCapture()
            } catch {
                guard !Task.isCancelled, self?.samples === output else { return }
                if let reason = error as? Failure { self?.failure = reason }
                else if (error as NSError).code == SCStreamError.Code.userDeclined.rawValue ||
                            !CGPreflightScreenCaptureAccess() { self?.failure = .denied }
                else { self?.failure = .startup }
                output.fail()
            }
        }
        return Data()
    }

    func stop() {
        capture?.cancel()
        samples = nil
        capture = nil
    }
}

@MainActor
final class AudioPlayback {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!
    private var queued = 0
    private var generation = 0

    init() throws {
        engine.attach(player)
        #if compiler(>=6.4)
        if #available(macOS 27, *) {
            try engine.connectNode(player, to: engine.mainMixerNode, format: format)
        } else {
            engine.connect(player, to: engine.mainMixerNode, format: format)
        }
        #else
        engine.connect(player, to: engine.mainMixerNode, format: format)
        #endif
    }

    static func decode(_ data: Data, format: AVAudioFormat) throws -> AVAudioPCMBuffer {
        let frames = data.count / AudioSamples.bytesPerFrame
        guard (1...AudioSamples.maxFrames).contains(frames), data.count == frames * AudioSamples.bytesPerFrame,
              format.channelCount == 2, !format.isInterleaved,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames)),
              let channels = buffer.floatChannelData else { throw ClipboardChannel.Failure.protocolError }
        buffer.frameLength = buffer.frameCapacity
        try data.withUnsafeBytes { bytes in
            for i in 0..<frames {
                for channel in 0..<2 {
                    let value = bytes.loadUnaligned(fromByteOffset: (2*i + channel) * 4, as: Float.self)
                    guard value.isFinite else { throw ClipboardChannel.Failure.protocolError }
                    channels[channel][i] = min(1, max(-1, value))
                }
            }
        }
        return buffer
    }

    func play(_ data: Data) throws {
        guard !data.isEmpty else { return }
        let buffer = try Self.decode(data, format: format)
        if queued > AudioSamples.maxFrames * 2 { stop() }
        if !engine.isRunning { try engine.start() }
        let current = generation, count = Int(buffer.frameLength)
        queued += count
        player.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.generation == current else { return }
                self.queued -= count
            }
        }
        if !player.isPlaying && queued >= 2400 {
            #if compiler(>=6.4)
            if #available(macOS 27, *) { try player.playAudio() }
            else { player.play() }
            #else
            player.play()
            #endif
        }
    }

    func stop() {
        generation &+= 1
        queued = 0
        player.stop()
        engine.stop()
    }
}
