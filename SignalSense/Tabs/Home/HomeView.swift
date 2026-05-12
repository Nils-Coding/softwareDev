import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: HomeViewModel?
    var detectionService: SoundDetectionService

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let viewModel {
                    monitoringHero(viewModel: viewModel)
                        .frame(maxHeight: .infinity)

                    bottomCards(viewModel: viewModel)
                        .padding(SSSpacing.sm)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(SSColors.groupedBackground)
            .navigationTitle("SignalSense")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                if viewModel == nil {
                    viewModel = HomeViewModel(
                        modelContext: modelContext,
                        detectionService: detectionService
                    )
                }
            }
        }
    }

    private func monitoringHero(viewModel: HomeViewModel) -> some View {
        VStack(spacing: SSSpacing.md) {
            ZStack {
                WaveformView(
                    amplitude: detectionService.currentAmplitude,
                    isActive: viewModel.isMonitoringActive,
                    color: statusColor(viewModel: viewModel)
                )
                .frame(width: 120, height: 120)

                Image(systemName: viewModel.isMonitoringActive ? "ear.fill" : "pause.fill")
                    .font(.title)
                    .foregroundStyle(statusColor(viewModel: viewModel))
            }
            .accessibilityHidden(true)

            VStack(spacing: SSSpacing.xxs) {
                Text(viewModel.statusTitle)
                    .font(.title2.weight(.semibold))

                Text(viewModel.statusSubtitle)
                    .font(.callout.weight(viewModel.isMonitoringActive ? .medium : .regular))
                    .foregroundStyle(.secondary)
                    .transition(.opacity)

                if viewModel.showsStatusProgress {
                    if let progress = viewModel.statusProgress {
                        ProgressView(value: progress)
                            .frame(maxWidth: 220)
                            .padding(.top, SSSpacing.xs)
                    } else {
                        ProgressView()
                            .padding(.top, SSSpacing.xs)
                    }
                }
            }
            .multilineTextAlignment(.center)
            .animation(.easeInOut(duration: 0.2), value: viewModel.statusSubtitle)
            .animation(.easeInOut(duration: 0.2), value: viewModel.showsStatusProgress)

            Button {
                viewModel.toggleMonitoring()
            } label: {
                Label(
                    monitoringButtonTitle(viewModel: viewModel),
                    systemImage: viewModel.isMonitoringActive ? "stop.fill" : "mic.fill"
                )
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, SSSpacing.sm)
                .background(viewModel.isMonitoringActive ? SSColors.critical : SSColors.success)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: SSRadius.md))
            }
            .padding(.horizontal, SSSpacing.xl)
            .disabled(viewModel.isPreparingModel)
            .accessibilityLabel(viewModel.isMonitoringActive ? "Stop sound monitoring" : "Start sound monitoring")

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }

    private func statusColor(viewModel: HomeViewModel) -> Color {
        if viewModel.isPreparingModel || viewModel.isWarmingUpAudio {
            return Color.accentColor
        }
        return viewModel.isMonitoringActive ? SSColors.success : SSColors.textTertiary
    }

    private func statusIcon(viewModel: HomeViewModel) -> String {
        if viewModel.isPreparingModel { return "cube.transparent" }
        if viewModel.isWarmingUpAudio { return "waveform" }
        return viewModel.isMonitoringActive ? "ear.fill" : "pause.fill"
    }

    private func monitoringButtonTitle(viewModel: HomeViewModel) -> String {
        if viewModel.isPreparingModel { return "Preparing Detection" }
        if viewModel.isWarmingUpAudio { return "Preparing Audio" }
        return viewModel.isMonitoringActive ? "Stop Monitoring" : "Start Monitoring"
    }

    private func bottomCards(viewModel: HomeViewModel) -> some View {
        VStack(spacing: SSSpacing.sm) {
            latestDetectionSection(viewModel: viewModel)
            statsSection(viewModel: viewModel)
        }
    }

    @ViewBuilder
    private func latestDetectionSection(viewModel: HomeViewModel) -> some View {
        if let event = viewModel.latestDetection {
            HStack(spacing: SSSpacing.sm) {
                Image(systemName: event.sfSymbol)
                    .font(.title3)
                    .foregroundStyle(SSColors.statusColor(for: event.alertLevel))
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Latest Detection")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.tertiary)
                        .textCase(.uppercase)
                    Text(event.displayName)
                        .font(.headline)
                    Text("\(event.confidenceLabel) confidence · \(event.relativeTime)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                StatusBadge(level: event.alertLevel)
            }
            .padding(SSSpacing.md)
            .background(SSColors.secondaryGroupedBackground)
            .clipShape(RoundedRectangle(cornerRadius: SSRadius.md))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(event.displayName) detected \(event.relativeTime). \(event.confidenceLabel) confidence. \(event.alertLevel.rawValue) priority.")
        }
    }

    private func statsSection(viewModel: HomeViewModel) -> some View {
        HStack(spacing: SSSpacing.sm) {
            statBox(
                title: "Detections Today",
                value: "\(viewModel.todayCount)",
                icon: "bell.badge.fill",
                iconColor: Color.accentColor
            )
            .accessibilityLabel("\(viewModel.todayCount) detected today")

            statBox(
                title: "Sounds Active",
                value: "\(viewModel.enabledCount)/\(viewModel.totalCategories)",
                icon: "checkmark.shield.fill",
                iconColor: SSColors.success
            )
            .accessibilityLabel("\(viewModel.enabledCount) of \(viewModel.totalCategories) sounds enabled")
        }
    }

    private func statBox(title: String, value: String, icon: String, iconColor: Color) -> some View {
        VStack(spacing: SSSpacing.sm) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(iconColor)

            Text(value)
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, SSSpacing.lg)
        .background(SSColors.secondaryGroupedBackground)
        .clipShape(RoundedRectangle(cornerRadius: SSRadius.md))
    }
}

#Preview {
    HomeView(detectionService: SoundDetectionService())
        .modelContainer(for: [SoundEventRecord.self, SoundCategoryRecord.self, AlertPreferenceRecord.self], inMemory: true)
}
