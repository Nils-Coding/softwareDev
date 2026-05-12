import Foundation
import SwiftData

@MainActor
@Observable
final class HomeViewModel {
    private var modelContext: ModelContext
    let detectionService: SoundDetectionService

    init(modelContext: ModelContext, detectionService: SoundDetectionService) {
        self.modelContext = modelContext
        self.detectionService = detectionService
    }

    var isMonitoringActive: Bool {
        detectionService.isListening
    }

    var isPreparingModel: Bool {
        detectionService.isLoadingModel
    }

    var isWarmingUpAudio: Bool {
        detectionService.audioWarmupProgress != nil
    }

    var statusTitle: String {
        if isPreparingModel { return "Preparing Detection" }
        if isWarmingUpAudio { return "Preparing Audio" }
        return isMonitoringActive ? "Listening" : "Paused"
    }

    var statusSubtitle: String {
        if isPreparingModel { return "Loading sound recognition" }
        if isWarmingUpAudio { return "Building the first audio window" }
        return isMonitoringActive ? "Listening for important sounds" : "Tap Start to begin detection"
    }

    var statusProgress: Double? {
        detectionService.audioWarmupProgress
    }

    var showsStatusProgress: Bool {
        isPreparingModel || isWarmingUpAudio
    }

    var errorMessage: String? {
        detectionService.errorMessage
    }

    func toggleMonitoring() {
        if detectionService.isListening {
            detectionService.stop()
        } else if detectionService.isLoadingModel {
            return
        } else {
            detectionService.start(modelContext: modelContext)
        }
    }

    var recentEvents: [SoundEventRecord] {
        var descriptor = FetchDescriptor<SoundEventRecord>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        descriptor.fetchLimit = 20
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    var latestDetection: SoundEventRecord? {
        recentEvents.first
    }

    var todayCount: Int {
        let startOfDay = Calendar.current.startOfDay(for: .now)
        let predicate = #Predicate<SoundEventRecord> { $0.timestamp >= startOfDay }
        let descriptor = FetchDescriptor(predicate: predicate)
        return (try? modelContext.fetchCount(descriptor)) ?? 0
    }

    var enabledCount: Int {
        let predicate = #Predicate<SoundCategoryRecord> { $0.isEnabled }
        let descriptor = FetchDescriptor(predicate: predicate)
        return (try? modelContext.fetchCount(descriptor)) ?? 0
    }

    var totalCategories: Int {
        SoundCategoryRegistry.allCategories.count
    }
}
