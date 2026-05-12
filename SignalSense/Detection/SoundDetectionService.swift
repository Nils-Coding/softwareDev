import AudioToolbox
import AVFoundation
import CoreHaptics
import Foundation
import SwiftData
import UIKit
import UserNotifications
import WatchConnectivity

enum ChunkVerdict: Equatable {
    case idle
    case silence
    case noiseDominated(noiseScore: Float)
    case listening
    case candidate(categoryID: String, displayName: String, score: Float, frames: Int, needed: Int)
}

struct DetectionAlert: Identifiable, Equatable {
    let id = UUID()
    let categoryID: String
    let displayName: String
    let sfSymbol: String
    let alertLevel: AlertLevel
    let confidence: Double
    let timestamp: Date

    static func == (lhs: DetectionAlert, rhs: DetectionAlert) -> Bool {
        lhs.id == rhs.id
    }
}

struct AlertSuppressionPolicy {
    var priorityOnlyEnabled: Bool
    var nightModeEnabled: Bool
    var repeatAlertsEnabled: Bool
    var calendar: Calendar = .current

    var cooldownDuration: TimeInterval {
        repeatAlertsEnabled ? 60 : 30
    }

    func allowsAlert(for category: SoundCategory, lastAlertDate: Date?, now: Date) -> Bool {
        if priorityOnlyEnabled,
           category.alertLevel != .critical && category.alertLevel != .warning {
            return false
        }

        if nightModeEnabled,
           isNightModeActive(at: now),
           category.alertLevel == .info || category.alertLevel == .low {
            return false
        }

        if let lastAlertDate,
           now.timeIntervalSince(lastAlertDate) < cooldownDuration {
            return false
        }

        return true
    }

    func isNightModeActive(at date: Date) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= 22 || hour < 7
    }
}

@MainActor
@Observable
final class SoundDetectionService {

    static let maxWindowFrames = 40

    static let noiseDominanceMargin: Float = 1.2

    var isListening = false
    var isLoadingModel = false
    var audioWarmupProgress: Double?
    var errorMessage: String?

    var currentPrediction: (label: String, score: Float)?

    var pendingAlert: DetectionAlert?

    var lastSpectrogram: [Float] = []
    var lastRawTop: [(label: String, score: Float)] = []
    var lastNormalizedTop: [(label: String, score: Float)] = []
    var categoryFrameCounts: [String: Int] = [:]
    var lastVerdict: ChunkVerdict = .idle
    var lastNoiseScore: Float = 0
    var lastInputRMS: Float = 0
    var lastAGCGain: Float = 1.0

    var flashAlertLevel: AlertLevel?

    var currentAmplitude: Float = 0

    private var classifier: SSLAMDetectionBackend?
    private var capture: AudioCapture?
    private var inferring = false
    private var modelContext: ModelContext?

    private struct FrameSnapshot {

        let scores: [String: Float]

        let noiseScore: Float
    }
    private var recentFrames: [FrameSnapshot] = []
    private let maxWindow = SoundDetectionService.maxWindowFrames

    private let rearmSilentFrames = 5
    private var consecutiveSilentFrames: [String: Int] = [:]
    private var firedCategories: Set<String> = []

    private var enabledCategoryIDs: Set<String> = []

    private let watchSessionDelegate = WatchSessionDelegate()

    private var hapticEngine: CHHapticEngine?
    private let hapticGenerator = UINotificationFeedbackGenerator()
    private var hapticLoopTask: Task<Void, Never>?

    private var alertAudioPlayer: AVAudioPlayer?

    private var vibrationEnabled = true
    private var visualFlashEnabled = true
    private var flashlightEnabled = true
    private var nightModeEnabled = true
    private var priorityOnlyEnabled = false
    private var repeatAlertsEnabled = false
    private var watchMirroringEnabled = false
    private var lastAlertTimesByCategoryID: [String: Date] = [:]

    private var flashlightTask: Task<Void, Never>?

    func stopAlertAudio() {
        hapticLoopTask?.cancel()
        hapticLoopTask = nil
        flashlightTask?.cancel()
        flashlightTask = nil
        setTorch(on: false)
        alertAudioPlayer?.stop()
        alertAudioPlayer = nil

        capture?.setMuted(false)
    }

    private func startHapticAndAudioLoop(for level: AlertLevel) {

        capture?.setMuted(true)
        playInAppAlertSound(for: level)

        if vibrationEnabled {
            startVibrationLoop()
        }
        if flashlightEnabled {
            startFlashlightStrobe()
        }
    }

    private func startVibrationLoop() {
        hapticLoopTask?.cancel()

        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = hapticEngine else {

            hapticLoopTask = Task.detached {
                while !Task.isCancelled {
                    AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
                    try? await Task.sleep(for: .milliseconds(1500))
                }
            }
            return
        }

        let pattern: CHHapticPattern
        do {
            var events: [CHHapticEvent] = []
            events.append(CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                ],
                relativeTime: 0,
                duration: 1.5
            ))
            for i in 0..<10 {
                events.append(CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                    ],
                    relativeTime: Double(i) * 0.15
                ))
            }
            pattern = try CHHapticPattern(events: events, parameters: [])
        } catch {
            return
        }

        hapticLoopTask = Task { @MainActor in
            while !Task.isCancelled {
                do {

                    try await engine.start()
                    let player = try engine.makePlayer(with: pattern)
                    try player.start(atTime: CHHapticTimeImmediate)
                } catch {

                }
                try? await Task.sleep(for: .milliseconds(1500))
            }
        }
    }

    private func startFlashlightStrobe() {
        flashlightTask?.cancel()
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }

        flashlightTask = Task.detached { [weak self] in
            var on = false
            while !Task.isCancelled {
                on.toggle()
                self?.setTorch(on: on)

                try? await Task.sleep(for: .milliseconds(200))
            }
            self?.setTorch(on: false)
        }
    }

    private nonisolated func setTorch(on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            if on {
                try device.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel)
            } else {
                device.torchMode = .off
            }
        } catch {

        }
    }

    func start(modelContext: ModelContext) {
        guard !isListening, !isLoadingModel else { return }
        self.modelContext = modelContext
        errorMessage = nil
        recentFrames.removeAll()
        consecutiveSilentFrames.removeAll()
        firedCategories.removeAll()

        let catDescriptor = FetchDescriptor<SoundCategoryRecord>(
            predicate: #Predicate { $0.isEnabled }
        )
        enabledCategoryIDs = Set((try? modelContext.fetch(catDescriptor))?.map(\.categoryID) ?? [])

        let prefDescriptor = FetchDescriptor<AlertPreferenceRecord>()
        if let prefs = try? modelContext.fetch(prefDescriptor) {
            for pref in prefs {
                switch pref.key {
                case "vibration":     vibrationEnabled = pref.isEnabled
                case "visual_flash":  visualFlashEnabled = pref.isEnabled
                case "flashlight":    flashlightEnabled = pref.isEnabled
                case "night_mode":    nightModeEnabled = pref.isEnabled
                case "priority_only": priorityOnlyEnabled = pref.isEnabled
                case "repeat_alerts": repeatAlertsEnabled = pref.isEnabled
                case "apple_watch":   watchMirroringEnabled = pref.isEnabled
                default: break
                }
            }
        }

        setupHaptics()
        hapticGenerator.prepare()
        setupWatchConnectivity()

        UIApplication.shared.isIdleTimerDisabled = true

        if classifier == nil {
            isLoadingModel = true
            audioWarmupProgress = nil
            Task { @MainActor [weak self] in
                guard let self else { return }
                defer { self.isLoadingModel = false }
                do {
                    self.classifier = try await SSLAMDetectionBackend.loadInstalledModel()
                } catch {
                    self.errorMessage = "Failed to load SSLAM model: \(error.localizedDescription)"
                    return
                }

                do {
                    try self.startCapture()
                } catch {
                    self.audioWarmupProgress = nil
                    self.errorMessage = "Microphone error: \(error.localizedDescription)"
                }
            }
            return
        }

        do {
            try startCapture()
        } catch {
            audioWarmupProgress = nil
            errorMessage = "Microphone error: \(error.localizedDescription)"
        }
    }

    private func startCapture() throws {

        let cap = AudioCapture()
        audioWarmupProgress = 0
        cap.onWarmupProgress = { [weak self] progress in
            guard let self else { return }
            Task { @MainActor in
                self.audioWarmupProgress = progress >= 1 ? nil : progress
            }
        }
        cap.onAudioChunk = { [weak self] samples, captureTime in
            guard let self else { return }
            Task { @MainActor in
                self.processChunk(samples: samples)
            }
        }

        do {
            try cap.start()
            capture = cap
            isListening = true
        } catch {
            errorMessage = "Microphone error: \(error.localizedDescription)"
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    func stop() {
        stopAlertAudio()
        pendingAlert = nil
        capture?.stop()
        capture = nil
        isListening = false
        isLoadingModel = false
        audioWarmupProgress = nil
        currentPrediction = nil
        recentFrames.removeAll()
        consecutiveSilentFrames.removeAll()
        firedCategories.removeAll()
        lastAlertTimesByCategoryID.removeAll()
        lastSpectrogram = []
        lastRawTop = []
        lastNormalizedTop = []
        categoryFrameCounts = [:]
        lastVerdict = .idle
        lastNoiseScore = 0
        lastInputRMS = 0
        lastAGCGain = 1.0
        currentAmplitude = 0
        flashAlertLevel = nil
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func processChunk(samples: [Float]) {
        guard !inferring, let classifier else { return }
        inferring = true

        let inputRMS = capture?.inputLevelRMS ?? 0
        lastInputRMS = inputRMS
        lastAGCGain = capture?.agcGain ?? 1.0
        currentAmplitude = min(inputRMS * 8.0, 1.0)

        if inputRMS < AudioDenoiser.energyGateRMS {
            audioWarmupProgress = nil
            currentPrediction = nil
            pushFrame(FrameSnapshot(scores: [:], noiseScore: 0))
            lastVerdict = .silence
            refreshDebugCounts()
            inferring = false
            return
        }

        Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.inferring = false }

            do {
                let result = try await classifier.classify(samples: samples)
                let normalized = SoundCategoryRegistry.normalize(predictions: result.predictions, topK: 5)

                self.audioWarmupProgress = nil
                self.currentPrediction = normalized.topPredictions.first.map { ($0.label, $0.score) }
                self.lastSpectrogram = []
                self.lastRawTop = result.topPredictions
                self.lastNormalizedTop = normalized.topPredictions.map { ($0.label, $0.score) }

                let noiseScore = normalized.categoryScores["background_noise"] ?? 0
                self.lastNoiseScore = noiseScore

                var frameScores: [String: Float] = [:]
                for (categoryID, score) in normalized.categoryScores
                where categoryID != "background_noise" && self.enabledCategoryIDs.contains(categoryID) {
                    frameScores[categoryID] = score
                }

                self.pushFrame(FrameSnapshot(scores: frameScores, noiseScore: noiseScore))

                self.lastVerdict = .listening

                self.checkForTrigger()
                self.refreshDebugCounts()

            } catch {
                self.errorMessage = error.localizedDescription
            }
        }
    }

    private func pushFrame(_ frame: FrameSnapshot) {
        recentFrames.append(frame)
        if recentFrames.count > maxWindow {
            recentFrames.removeFirst(recentFrames.count - maxWindow)
        }

        for catID in enabledCategoryIDs {
            guard let category = SoundCategoryRegistry.category(forID: catID) else { continue }
            let score = frame.scores[catID] ?? 0
            if score >= category.detectionProfile.minScore {
                consecutiveSilentFrames[catID] = 0
            } else {
                consecutiveSilentFrames[catID, default: 0] += 1
                if firedCategories.contains(catID),
                   (consecutiveSilentFrames[catID] ?? 0) >= rearmSilentFrames {
                    firedCategories.remove(catID)
                }
            }
        }
    }

    private func qualifyingFrames(for category: SoundCategory)
        -> (count: Int, bestScore: Float)
    {
        let profile = category.detectionProfile
        let lookback = recentFrames.suffix(profile.windowFrames)
        var count = 0
        var best: Float = 0
        for frame in lookback {
            guard let score = frame.scores[category.id] else { continue }
            let noiseFloor = frame.noiseScore * SoundDetectionService.noiseDominanceMargin
            if score >= profile.minScore && score >= noiseFloor {
                count += 1
                if score > best { best = score }
            }
        }
        return (count, best)
    }

    private func refreshDebugCounts() {
        var counts: [String: Int] = [:]
        var leading: (catID: String, ratio: Double, frames: Int, needed: Int, score: Float)?

        for catID in enabledCategoryIDs {
            guard let category = SoundCategoryRegistry.category(forID: catID) else { continue }
            let (count, best) = qualifyingFrames(for: category)
            counts[catID] = count
            guard count > 0 else { continue }
            let needed = category.detectionProfile.triggerFrames
            let ratio = Double(count) / Double(needed)
            if leading == nil || ratio > leading!.ratio {
                leading = (catID, ratio, count, needed, best)
            }
        }
        categoryFrameCounts = counts

        if case .silence = lastVerdict { return }
        if case .listening = lastVerdict, let last = recentFrames.last {

            let suppressed = last.scores.contains { _, score in
                score >= 0.20 && score < last.noiseScore * SoundDetectionService.noiseDominanceMargin
            }
            if suppressed && leading == nil {
                lastVerdict = .noiseDominated(noiseScore: last.noiseScore)
                return
            }
        }
        if let l = leading,
           let category = SoundCategoryRegistry.category(forID: l.catID) {
            lastVerdict = .candidate(
                categoryID: l.catID,
                displayName: category.displayName,
                score: l.score,
                frames: l.frames,
                needed: l.needed
            )
        }
    }

    private func checkForTrigger() {
        for catID in enabledCategoryIDs {
            guard let category = SoundCategoryRegistry.category(forID: catID) else { continue }
            let profile = category.detectionProfile
            let (count, best) = qualifyingFrames(for: category)
            guard count >= profile.triggerFrames else { continue }

            if firedCategories.contains(catID) { continue }

            let confidence = Double(best > 0 ? best : Float(count) / Float(profile.windowFrames))
            if shouldSuppressAlert(for: category, at: .now) {
                markTriggerCycleComplete(for: category.id)
                return
            }
            fireAlert(for: category, confidence: confidence)
            return
        }
    }

    private func shouldSuppressAlert(for category: SoundCategory, at now: Date) -> Bool {
        let policy = AlertSuppressionPolicy(
            priorityOnlyEnabled: priorityOnlyEnabled,
            nightModeEnabled: nightModeEnabled,
            repeatAlertsEnabled: repeatAlertsEnabled
        )
        return !policy.allowsAlert(
            for: category,
            lastAlertDate: lastAlertTimesByCategoryID[category.id],
            now: now
        )
    }

    private func fireAlert(for category: SoundCategory, confidence: Double) {
        startHapticAndAudioLoop(for: category.alertLevel)
        if visualFlashEnabled {
            flashAlertLevel = category.alertLevel
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(1200))
                self.flashAlertLevel = nil
            }
        }
        if let modelContext {
            let record = SoundEventRecord(
                categoryID: category.id,
                yamnetLabel: category.displayName,
                confidence: confidence,
                timestamp: .now
            )
            modelContext.insert(record)
            try? modelContext.save()
        }

        let alert = DetectionAlert(
            categoryID: category.id,
            displayName: category.displayName,
            sfSymbol: category.sfSymbol,
            alertLevel: category.alertLevel,
            confidence: confidence,
            timestamp: .now
        )
        pendingAlert = alert

        sendLocalNotification(for: category, confidence: confidence)
        mirrorAlertToWatch(alert)

        lastAlertTimesByCategoryID[category.id] = alert.timestamp
        markTriggerCycleComplete(for: category.id)
    }

    private func markTriggerCycleComplete(for categoryID: String) {
        firedCategories.insert(categoryID)
        consecutiveSilentFrames[categoryID] = 0
        recentFrames.removeAll()
        categoryFrameCounts = [:]
    }

    private func setupWatchConnectivity() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = watchSessionDelegate
        WCSession.default.activate()
    }

    private func mirrorAlertToWatch(_ alert: DetectionAlert) {
        guard watchMirroringEnabled, WCSession.isSupported() else { return }

        let payload: [String: Any] = [
            "category": alert.categoryID,
            "name": alert.displayName,
            "level": alert.alertLevel.rawValue.lowercased(),
            "icon": alert.sfSymbol,
            "confidence": alert.confidence,
            "timestamp": alert.timestamp.timeIntervalSince1970
        ]

        let session = WCSession.default
        if session.activationState != .activated {
            session.activate()
        }
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        }
        session.transferUserInfo(payload)
    }

    private func setupHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let engine = try CHHapticEngine()

            engine.playsHapticsOnly = true
            engine.isAutoShutdownEnabled = false
            engine.resetHandler = { [weak engine] in
                try? engine?.start()
            }
            engine.stoppedHandler = { [weak engine] _ in
                try? engine?.start()
            }
            try engine.start()
            hapticEngine = engine
        } catch {
            hapticEngine = nil
        }
    }

    private func playHapticAlert(for level: AlertLevel) {
        guard let engine = hapticEngine else {
            switch level {
            case .critical: hapticGenerator.notificationOccurred(.error)
            case .warning:  hapticGenerator.notificationOccurred(.warning)
            case .info:     hapticGenerator.notificationOccurred(.success)
            case .low:      break
            }
            hapticGenerator.prepare()
            return
        }
        do {
            var events: [CHHapticEvent] = []
            switch level {
            case .critical:
                for i in 0..<5 {
                    let t = Double(i) * 0.25
                    events.append(CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                        ],
                        relativeTime: t
                    ))
                }
                events.append(CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                    ],
                    relativeTime: 0,
                    duration: 1.5
                ))
            case .warning:
                for i in 0..<3 {
                    let t = Double(i) * 0.30
                    events.append(CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8)
                        ],
                        relativeTime: t
                    ))
                }
            case .info:
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                return
            case .low:
                return
            }
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            switch level {
            case .critical: hapticGenerator.notificationOccurred(.error)
            case .warning:  hapticGenerator.notificationOccurred(.warning)
            default: break
            }
            hapticGenerator.prepare()
        }
    }

    private func hearingDeviceConnected() -> Bool {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        return outputs.contains {
            $0.portType == .bluetoothHFP
            || $0.portType == .bluetoothA2DP
            || $0.portType == .bluetoothLE
        }
    }

    private func playInAppAlertSound(for level: AlertLevel) {
        guard level != .low else { return }
        let (frequency, duration, repeats): (Float, Float, Int) = switch level {
        case .critical: (880, 0.25, 4)
        case .warning:  (660, 0.30, 2)
        default:        (440, 0.20, 1)
        }
        let data = generateToneData(frequency: frequency, duration: duration, repeats: repeats)
        alertAudioPlayer = try? AVAudioPlayer(data: data, fileTypeHint: "wav")
        alertAudioPlayer?.volume = 1.0
        alertAudioPlayer?.numberOfLoops = -1
        alertAudioPlayer?.play()
    }

    private func generateToneData(frequency: Float, duration: Float, repeats: Int) -> Data {
        let sampleRate: Float = 44100
        let frameCount = Int(sampleRate * duration)
        let silenceFrames = Int(sampleRate * 0.05)
        var samples = [Int16]()
        samples.reserveCapacity((frameCount + silenceFrames) * repeats)

        for _ in 0..<repeats {
            let omega = 2.0 * Float.pi * frequency / sampleRate
            for i in 0..<frameCount {
                let fadeFrames = min(441, frameCount / 4)
                let env: Float = i < fadeFrames
                    ? Float(i) / Float(fadeFrames)
                    : i > frameCount - fadeFrames
                        ? Float(frameCount - i) / Float(fadeFrames)
                        : 1.0
                samples.append(Int16(sin(omega * Float(i)) * 0.9 * env * Float(Int16.max)))
            }
            samples.append(contentsOf: [Int16](repeating: 0, count: silenceFrames))
        }

        let dataBytes = samples.count * 2
        var wav = Data()
        func u16(_ v: UInt16) -> [UInt8] { [UInt8(v & 0xFF), UInt8(v >> 8)] }
        func u32(_ v: UInt32) -> [UInt8] { [UInt8(v & 0xFF), UInt8((v >> 8) & 0xFF), UInt8((v >> 16) & 0xFF), UInt8(v >> 24)] }
        wav.append(contentsOf: "RIFF".utf8)
        wav.append(contentsOf: u32(UInt32(dataBytes + 36)))
        wav.append(contentsOf: "WAVE".utf8)
        wav.append(contentsOf: "fmt ".utf8)
        wav.append(contentsOf: u32(16))
        wav.append(contentsOf: u16(1))
        wav.append(contentsOf: u16(1))
        wav.append(contentsOf: u32(44100))
        wav.append(contentsOf: u32(88200))
        wav.append(contentsOf: u16(2))
        wav.append(contentsOf: u16(16))
        wav.append(contentsOf: "data".utf8)
        wav.append(contentsOf: u32(UInt32(dataBytes)))
        for s in samples {
            wav.append(contentsOf: u16(UInt16(bitPattern: s)))
        }
        return wav
    }

    private func sendLocalNotification(for category: SoundCategory, confidence: Double) {
        let content = UNMutableNotificationContent()
        content.title = "\(category.displayName) Detected"
        content.body = "\(category.shortDescription) — \(Int(confidence * 100))% confidence"

        content.sound = .defaultCriticalSound(withAudioVolume: 1.0)
        content.interruptionLevel = .critical

        if let attachment = makeNotificationAttachment(for: category) {
            content.attachments = [attachment]
        }

        let request = UNNotificationRequest(
            identifier: "detection-\(category.id)-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    private func makeNotificationAttachment(for category: SoundCategory) -> UNNotificationAttachment? {
        let config = UIImage.SymbolConfiguration(pointSize: 120, weight: .bold)
        guard let symbol = UIImage(systemName: category.sfSymbol, withConfiguration: config) else { return nil }

        let tintColor = UIColor(SSColors.statusColor(for: category.alertLevel))
        let renderer = UIGraphicsImageRenderer(size: symbol.size)
        let tinted = renderer.image { ctx in
            tintColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: symbol.size))
            symbol.draw(at: .zero, blendMode: .destinationIn, alpha: 1.0)
        }

        let tmpURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("alert-icon-\(category.id).png")
        guard let data = tinted.pngData() else { return nil }
        try? data.write(to: tmpURL)
        return try? UNNotificationAttachment(identifier: "alert-icon", url: tmpURL, options: nil)
    }

    static func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge, .criticalAlert]
        ) { _, _ in }
    }
}

private final class WatchSessionDelegate: NSObject, WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }
}
