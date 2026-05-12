import AVFoundation
import Foundation

final class AudioCapture {

    static let sampleRate = 16_000
    static let sslamFrameSamples = 400 + (1_024 - 1) * 160
    static let initialFrameSamples = 2 * sampleRate
    static let hopSamples = 16_000

    var onAudioChunk: ((_ samples: [Float], _ captureTime: CFAbsoluteTime) -> Void)?
    var onWarmupProgress: ((_ progress: Double) -> Void)?

    private let engine = AVAudioEngine()
    private var buffer: [Float] = []
    private var timestampBuffer: [(count: Int, time: CFAbsoluteTime)] = []
    private let bufferLock = NSLock()
    private let denoiser = AudioDenoiser()
    private var interruptionObserver: NSObjectProtocol?
    private var routeChangeObserver: NSObjectProtocol?

    var inputLevelRMS: Float { isMuted ? 0 : denoiser.lastInputRMS }

    var agcGain: Float { denoiser.currentGain }

    private var isMuted = false

    func setMuted(_ muted: Bool) {
        bufferLock.lock()
        isMuted = muted
        if muted {

            buffer = [Float](repeating: 0, count: buffer.count)
        }
        bufferLock.unlock()
    }

    private let targetSampleRate = Double(AudioCapture.sampleRate)
    private let frameSamples = AudioCapture.sslamFrameSamples
    private let initialFrameSamples = AudioCapture.initialFrameSamples
    private let hopSamples = AudioCapture.hopSamples
    private var samplesSinceLastEmission = 0

    func start() throws {

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.mixWithOthers, .allowBluetoothHFP, .allowBluetoothA2DP, .defaultToSpeaker])
        try session.setPreferredSampleRate(targetSampleRate)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let inputNode = engine.inputNode
        let nativeFmt = inputNode.outputFormat(forBus: 0)

        guard let targetFmt = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: targetSampleRate,
            channels: 1,
            interleaved: false
        ) else { throw CaptureError.formatUnavailable }

        let converter = nativeFmt.sampleRate != targetSampleRate
            ? AVAudioConverter(from: nativeFmt, to: targetFmt)
            : nil

        inputNode.installTap(onBus: 0, bufferSize: 4096, format: nativeFmt) { [weak self] pcmBuf, _ in
            guard let self else { return }

            let samples: [Float]
            if let converter {
                let ratio = self.targetSampleRate / nativeFmt.sampleRate
                let outFrames = AVAudioFrameCount(Double(pcmBuf.frameLength) * ratio) + 1
                guard let outBuf = AVAudioPCMBuffer(pcmFormat: targetFmt, frameCapacity: outFrames) else { return }
                var error: NSError?
                converter.convert(to: outBuf, error: &error) { _, status in
                    status.pointee = .haveData
                    return pcmBuf
                }
                guard error == nil, let data = outBuf.floatChannelData?[0] else { return }
                samples = Array(UnsafeBufferPointer(start: data, count: Int(outBuf.frameLength)))
            } else {

                let channelCount = Int(nativeFmt.channelCount)
                guard let data = pcmBuf.floatChannelData else { return }
                let frameCount = Int(pcmBuf.frameLength)
                if channelCount == 1 {
                    samples = Array(UnsafeBufferPointer(start: data[0], count: frameCount))
                } else {
                    var mono = [Float](repeating: 0, count: frameCount)
                    for ch in 0..<channelCount {
                        let chData = UnsafeBufferPointer(start: data[ch], count: frameCount)
                        for i in 0..<frameCount { mono[i] += chData[i] }
                    }
                    let inv = 1.0 / Float(channelCount)
                    samples = mono.map { $0 * inv }
                }
            }

            var cleaned = samples
            self.denoiser.filterInPlace(&cleaned)
            self.denoiser.applyAGC(&cleaned)

            if self.isMuted || self.denoiser.lastInputRMS < AudioDenoiser.energyGateRMS {
                for i in 0..<cleaned.count { cleaned[i] = 0 }
            }

            self.push(cleaned, at: CFAbsoluteTimeGetCurrent())
        }

        denoiser.reset()

        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            self?.handleInterruption(notification)
        }

        routeChangeObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] _ in
            guard let self, !self.engine.isRunning else { return }
            try? AVAudioSession.sharedInstance().setActive(true)
            try? self.engine.start()
        }

        try engine.start()
    }

    func stop() {
        if let obs = interruptionObserver { NotificationCenter.default.removeObserver(obs) }
        if let obs = routeChangeObserver  { NotificationCenter.default.removeObserver(obs) }
        interruptionObserver = nil
        routeChangeObserver  = nil
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        bufferLock.lock()
        buffer.removeAll()
        timestampBuffer.removeAll()
        samplesSinceLastEmission = 0
        bufferLock.unlock()
        denoiser.reset()
    }

    private func handleInterruption(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue)
        else { return }
        if type == .ended {
            try? AVAudioSession.sharedInstance().setActive(true)
            if !engine.isRunning { try? engine.start() }
        }
    }

    private func push(_ samples: [Float], at time: CFAbsoluteTime) {
        bufferLock.lock()
        buffer.append(contentsOf: samples)
        timestampBuffer.append((count: samples.count, time: time))

        samplesSinceLastEmission += samples.count

        if buffer.count > frameSamples {
            trimOldestSamples(buffer.count - frameSamples)
        }

        let warmupProgress = min(Double(buffer.count) / Double(initialFrameSamples), 1.0)

        guard buffer.count >= initialFrameSamples else {
            bufferLock.unlock()
            onWarmupProgress?(warmupProgress)
            return
        }

        guard samplesSinceLastEmission >= hopSamples || buffer.count == initialFrameSamples else {
            bufferLock.unlock()
            onWarmupProgress?(warmupProgress)
            return
        }

        let captureTime = timestampBuffer.first?.time ?? time
        let chunk = Array(buffer)
        samplesSinceLastEmission = 0
        bufferLock.unlock()

        onWarmupProgress?(1.0)
        onAudioChunk?(chunk, captureTime)
    }

    private func trimOldestSamples(_ count: Int) {
        let removable = min(count, buffer.count)
        guard removable > 0 else { return }

        buffer.removeFirst(removable)

        var remaining = removable
        while remaining > 0, !timestampBuffer.isEmpty {
            if timestampBuffer[0].count <= remaining {
                remaining -= timestampBuffer[0].count
                timestampBuffer.removeFirst()
            } else {
                timestampBuffer[0].count -= remaining
                remaining = 0
            }
        }
    }
}

enum CaptureError: Error, LocalizedError {
    case formatUnavailable
    var errorDescription: String? { "Could not create 16 kHz mono audio format" }
}
