#if DEBUG
import SwiftUI
import SwiftData

struct DebugDetectionView: View {

    let detectionService: SoundDetectionService

    @Environment(\.modelContext) private var modelContext
    @State private var startedHere = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                spectrogramCard
                inputLevelCard
                verdictCard
                countdownCard
                predictionsCard(
                    title: "App Categories",
                    predictions: detectionService.lastNormalizedTop
                )
                predictionsCard(
                    title: "Raw Detection",
                    predictions: detectionService.lastRawTop
                )
            }
            .padding()
        }
        .navigationTitle("Detection Debug")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !detectionService.isListening {
                detectionService.start(modelContext: modelContext)
                startedHere = true
            }
        }
        .onDisappear {
            if startedHere {
                detectionService.stop()
            }
        }
    }

    private var spectrogramCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Live Spectrogram (post HPF + AGC)")
                .font(.headline)
            Group {
                if detectionService.lastSpectrogram.count == 96 * 64 {
                    SpectrogramView(data: detectionService.lastSpectrogram)
                } else {
                    placeholder(text: "Waiting for audio…")
                }
            }
            .frame(height: 160)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
            )
            HStack {
                Text("Audio features handled internally")
                Spacer()
                Text("Noise score: \(percent(detectionService.lastNoiseScore))")
            }
            .font(.caption2.monospaced())
            .foregroundStyle(.secondary)
        }
    }

    private var inputLevelCard: some View {
        let rms = detectionService.lastInputRMS
        let gate = AudioDenoiser.energyGateRMS

        let dB = 20 * log10(max(rms, 1e-6))
        let meterFraction = Double(min(max((dB + 80) / 70, 0), 1))
        let gateFraction = Double(min(max((20 * log10(gate) + 80) / 70, 0), 1))
        let belowGate = rms < gate
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Input Level")
                    .font(.headline)
                Spacer()
                Text(String(format: "%.1f dBFS", dB))
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.secondary.opacity(0.18))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(belowGate ? Color.gray : Color.green)
                        .frame(width: geo.size.width * meterFraction)
                    Rectangle()
                        .fill(Color.red.opacity(0.7))
                        .frame(width: 2)
                        .offset(x: geo.size.width * gateFraction)
                }
            }
            .frame(height: 14)
            HStack {
                Text(String(format: "RMS %.4f  (gate %.4f)", rms, gate))
                Spacer()
                Text(String(format: "AGC ×%.1f", detectionService.lastAGCGain))
            }
            .font(.caption2.monospaced())
            .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var verdictCard: some View {
        HStack(spacing: 12) {
            Image(systemName: verdictIcon)
                .font(.title2)
                .frame(width: 32)
                .foregroundStyle(verdictColor)
            VStack(alignment: .leading, spacing: 2) {
                Text(verdictTitle)
                    .font(.headline)
                Text(verdictSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding()
        .background(verdictColor.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var countdownCard: some View {
        let (label, frames, needed) = countdownState()
        let progress = needed > 0 ? Double(frames) / Double(needed) : 0
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Trigger Countdown")
                    .font(.headline)
                Spacer()
                Text("\(frames) / \(needed) frames")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: min(progress, 1))
                .progressViewStyle(.linear)
                .tint(progress >= 1 ? .red : .accentColor)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func predictionsCard(
        title: String,
        predictions: [(label: String, score: Float)]
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            if predictions.isEmpty {
                placeholder(text: "—")
                    .frame(height: 60)
            } else {
                ForEach(Array(predictions.enumerated()), id: \.offset) { _, item in
                    HStack {
                        Text(item.label)
                            .font(.subheadline)
                            .lineLimit(1)
                        Spacer()
                        Text(percent(item.score))
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .frame(width: 56, alignment: .trailing)
                        ProgressView(value: Double(min(max(item.score, 0), 1)))
                            .progressViewStyle(.linear)
                            .frame(width: 100)
                    }
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func placeholder(text: String) -> some View {
        ZStack {
            Color.secondary.opacity(0.12)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var verdictTitle: String {
        switch detectionService.lastVerdict {
        case .idle: return "Idle"
        case .silence: return "Silence"
        case .noiseDominated: return "Suppressed by Noise"
        case .listening: return "Listening"
        case .candidate(_, let name, _, _, _): return "Candidate: \(name)"
        }
    }

    private var verdictSubtitle: String {
        switch detectionService.lastVerdict {
        case .idle:
            return "Detection not running."
        case .silence:
            let measured = detectionService.lastInputRMS
            let gate = AudioDenoiser.energyGateRMS
            return String(format: "Below gate — RMS %.4f < %.4f.", measured, gate)
        case .noiseDominated(let n):
            return "Background noise dominant (\(percent(n)))."
        case .listening:
            return "No category above threshold this frame."
        case .candidate(_, _, let score, let frames, let needed):
            return "Score \(percent(score)), \(frames)/\(needed) frames in window."
        }
    }

    private var verdictIcon: String {
        switch detectionService.lastVerdict {
        case .idle: return "pause.circle"
        case .silence: return "speaker.slash.fill"
        case .noiseDominated: return "wind"
        case .listening: return "ear"
        case .candidate: return "waveform.path.ecg"
        }
    }

    private var verdictColor: Color {
        switch detectionService.lastVerdict {
        case .idle: return .gray
        case .silence: return .gray
        case .noiseDominated: return .orange
        case .listening: return .blue
        case .candidate: return .green
        }
    }

    private func countdownState() -> (label: String, frames: Int, needed: Int) {

        var leading: (catID: String, count: Int, needed: Int, ratio: Double)?
        for (catID, count) in detectionService.categoryFrameCounts where count > 0 {
            guard let category = SoundCategoryRegistry.category(forID: catID) else { continue }
            let needed = category.detectionProfile.triggerFrames
            let ratio = Double(count) / Double(needed)
            if leading == nil || ratio > leading!.ratio {
                leading = (catID, count, needed, ratio)
            }
        }
        if let l = leading,
           let category = SoundCategoryRegistry.category(forID: l.catID) {
            let profileTag = profileShortName(category.detectionProfile)
            return ("Leading: \(category.displayName) (\(profileTag))", l.count, l.needed)
        }
        return ("No active candidate.", 0, 0)
    }

    private func profileShortName(_ profile: DetectionProfile) -> String {
        switch profile {
        case .transient: return "transient"
        case .sustained: return "sustained"
        case .intermittent: return "intermittent"
        case .criticalAlert: return "critical"
        default: return "custom"
        }
    }

    private func percent(_ v: Float) -> String {
        String(format: "%3.0f%%", v * 100)
    }
}

#Preview {
    NavigationStack {
        DebugDetectionView(detectionService: SoundDetectionService())
    }
    .modelContainer(for: [SoundEventRecord.self, SoundCategoryRecord.self, AlertPreferenceRecord.self], inMemory: true)
}
#endif
