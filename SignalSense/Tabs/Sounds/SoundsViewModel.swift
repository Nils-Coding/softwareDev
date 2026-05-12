import Foundation
import SwiftData

@Observable
final class SoundsViewModel {
    private var modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    var categories: [SoundCategoryRecord] {
        let descriptor = FetchDescriptor<SoundCategoryRecord>(
            sortBy: [SortDescriptor(\.categoryID)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    var enabledCount: Int {
        categories.filter(\.isEnabled).count
    }

    func toggleCategory(_ category: SoundCategoryRecord) {
        category.isEnabled.toggle()
        try? modelContext.save()
    }

    func categoriesByLevel(_ level: AlertLevel) -> [SoundCategoryRecord] {
        categories.filter { $0.alertLevel == level }
    }
}
