import AVFoundation
import SSLAM
import SwiftData
import SwiftUI

private enum OnboardingStep {
    case intro
    case download
    case categories
}

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SoundCategoryRecord.categoryID) private var categories: [SoundCategoryRecord]

    private let skipClassSelection: Bool
    private let onComplete: () -> Void

    @State private var step: OnboardingStep
    @State private var selectedCategoryIDs: Set<String> = []
    @State private var isDownloading = false
    @State private var downloadProgress: Double?
    @State private var errorMessage: String?

    init(skipClassSelection: Bool = false, onComplete: @escaping () -> Void) {
        self.skipClassSelection = skipClassSelection
        self.onComplete = onComplete
        _step = State(initialValue: skipClassSelection ? .download : .intro)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                switch step {
                case .intro:
                    IntroStep {
                        step = .download
                    }
                case .download:
                    DownloadStep(
                        progress: downloadProgress,
                        isDownloading: isDownloading,
                        errorMessage: errorMessage,
                        retry: startDownload
                    )
                    .task {
                        await downloadModelIfNeeded()
                    }
                case .categories:
                    CategorySelectionStep(
                        categories: selectableCategories,
                        selectedCategoryIDs: $selectedCategoryIDs,
                        finish: saveSelectionAndComplete
                    )
                    .onAppear(perform: loadSelectionIfNeeded)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(SSColors.groupedBackground)
        }
    }

    private var selectableCategories: [SoundCategoryRecord] {
        categories.filter { $0.categoryID != "background_noise" }
    }

    private func startDownload() {
        Task {
            await downloadModelIfNeeded()
        }
    }

    private func downloadModelIfNeeded() async {
        guard !isDownloading else { return }
        if await SSLAMDetectionBackend.isModelInstalled() {
            finishDownloadStep()
            return
        }

        isDownloading = true
        downloadProgress = nil
        errorMessage = nil
        defer { isDownloading = false }

        do {
            for try await event in SSLAMClassifier.download(
                SSLAMModelCatalog.downloadURL,
                SSLAMModelCatalog.name
            ) {
                switch event {
                case .progress(let progress):
                    downloadProgress = progress.fractionCompleted
                case .finished:
                    downloadProgress = 1
                    finishDownloadStep()
                }
            }
        } catch {
            errorMessage = "SignalSense couldn't download the sound recognition engine. Check your internet connection and try again. Details: \(error.localizedDescription)"
        }
    }

    private func finishDownloadStep() {
        if skipClassSelection {
            requestMicPermissionAndComplete()
        } else {
            step = .categories
        }
    }

    private func loadSelectionIfNeeded() {
        guard selectedCategoryIDs.isEmpty else { return }
        selectedCategoryIDs = Set(selectableCategories.filter(\.isEnabled).map(\.categoryID))
    }

    private func saveSelectionAndComplete() {
        for category in selectableCategories {
            category.isEnabled = selectedCategoryIDs.contains(category.categoryID)
        }
        try? modelContext.save()
        requestMicPermissionAndComplete()
    }

    private func requestMicPermissionAndComplete() {
        AVAudioApplication.requestRecordPermission { _ in
            DispatchQueue.main.async {
                onComplete()
            }
        }
    }
}

private struct IntroStep: View {
    let continueAction: () -> Void
    @State private var page = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $page) {
                IntroPage(
                    systemImage: "ear.fill",
                    imageColor: SSColors.success,
                    title: "Never Miss a Sound",
                    description: "SignalSense continuously monitors environmental sounds — smoke alarms, doorbells, crying babies, sirens, and more — so you always know what's happening around you.",
                    tag: 0
                )

                IntroPage(
                    systemImage: "flashlight.on.fill",
                    imageColor: SSColors.warning,
                    title: "Smart Visual Alerts",
                    description: "When an important sound is detected, your screen flashes, the flashlight strobes, and your phone vibrates — no sound required.",
                    tag: 1
                )

                IntroPage(
                    systemImage: "antenna.radiowaves.left.and.right",
                    imageColor: Color.blue,
                    title: "Always On, Always Private",
                    description: "SignalSense runs completely on-device. No audio is ever recorded, stored, or sent anywhere. Your privacy is protected.",
                    tag: 2,
                    isLast: true,
                    onGetStarted: continueAction
                )
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 8) {
                ForEach(0..<3) { i in
                    Circle()
                        .fill(i == page ? Color.primary : Color.secondary.opacity(0.4))
                        .frame(width: i == page ? 8 : 6, height: i == page ? 8 : 6)
                        .animation(.spring(duration: 0.25), value: page)
                }
            }
            .padding(.bottom, 120)
        }
    }
}

private struct IntroPage: View {
    let systemImage: String
    let imageColor: Color
    let title: String
    let description: String
    let tag: Int
    var isLast = false
    var onGetStarted: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: SSSpacing.xl) {
            Spacer()

            ZStack {
                Circle()
                    .fill(imageColor.opacity(0.12))
                    .frame(width: 140, height: 140)
                Circle()
                    .fill(imageColor.opacity(0.22))
                    .frame(width: 104, height: 104)
                Image(systemName: systemImage)
                    .font(.system(size: 52))
                    .foregroundStyle(imageColor)
            }

            VStack(spacing: SSSpacing.sm) {
                Text(title)
                    .font(.title.weight(.bold))
                    .multilineTextAlignment(.center)

                Text(description)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, SSSpacing.xl)
            }

            Spacer()

            if isLast {
                Button(action: { onGetStarted?() }) {
                    Text("Continue")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, SSSpacing.sm)
                        .background(SSColors.success)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: SSRadius.md))
                }
                .padding(.horizontal, SSSpacing.xl)
                .padding(.bottom, SSSpacing.xxxl)
            } else {
                Color.clear
                    .frame(height: 56 + SSSpacing.xxxl)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .tag(tag)
    }
}

private struct DownloadStep: View {
    let progress: Double?
    let isDownloading: Bool
    let errorMessage: String?
    let retry: () -> Void

    var body: some View {
        VStack(spacing: SSSpacing.lg) {
            Spacer()

            Image(systemName: "icloud.and.arrow.down.fill")
                .font(.system(size: 48, weight: .semibold))
                .foregroundStyle(Color.accentColor)

            VStack(spacing: SSSpacing.xs) {
                Text("Downloading Detection")
                    .font(.title.weight(.bold))
                Text(progressLabel)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: progress)
                .progressViewStyle(.linear)
                .padding(.horizontal, SSSpacing.xl)

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, SSSpacing.xl)

                Button(action: retry) {
                    Label("Retry", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.borderedProminent)
            }

            Spacer()
        }
        .padding(.vertical, SSSpacing.xl)
    }

    private var progressLabel: String {
        guard let progress else {
            return isDownloading ? "Preparing..." : "Ready"
        }
        return "\(Int(progress * 100))%"
    }
}

private struct CategorySelectionStep: View {
    let categories: [SoundCategoryRecord]
    @Binding var selectedCategoryIDs: Set<String>
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: SSSpacing.xs) {
                Text("Choose Sounds")
                    .font(.largeTitle.weight(.bold))
                Text("\(selectedCategoryIDs.count) selected")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(SSSpacing.lg)

            List {
                ForEach(AlertLevel.allCases.sorted { $0.sortOrder < $1.sortOrder }) { level in
                    let items = categories.filter { $0.alertLevel == level }
                    if !items.isEmpty {
                        Section {
                            ForEach(items) { category in
                                CategoryToggleRow(
                                    category: category,
                                    isSelected: selectedCategoryIDs.contains(category.categoryID)
                                ) {
                                    toggle(category)
                                }
                            }
                        } header: {
                            StatusBadge(level: level)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)

            Button(action: finish) {
                Label("Finish Setup", systemImage: "checkmark")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, SSSpacing.sm)
            }
            .buttonStyle(.borderedProminent)
            .disabled(selectedCategoryIDs.isEmpty)
            .padding(SSSpacing.lg)
        }
    }

    private func toggle(_ category: SoundCategoryRecord) {
        if selectedCategoryIDs.contains(category.categoryID) {
            selectedCategoryIDs.remove(category.categoryID)
        } else {
            selectedCategoryIDs.insert(category.categoryID)
        }
    }
}

private struct CategoryToggleRow: View {
    let category: SoundCategoryRecord
    let isSelected: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: SSSpacing.sm) {
                Image(systemName: category.sfSymbol)
                    .foregroundStyle(SSColors.statusColor(for: category.alertLevel))
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(category.displayName)
                        .foregroundStyle(.primary)
                    Text(category.shortDescription)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(category.displayName), \(isSelected ? "selected" : "not selected")")
    }
}

#Preview {
    OnboardingView(skipClassSelection: false) {}
        .modelContainer(for: [SoundEventRecord.self, SoundCategoryRecord.self, AlertPreferenceRecord.self], inMemory: true)
}
