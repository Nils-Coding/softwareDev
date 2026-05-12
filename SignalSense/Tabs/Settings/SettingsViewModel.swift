import Foundation
import SwiftData

@Observable
final class SettingsViewModel {
    private var modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    var preferences: [AlertPreferenceRecord] {
        let descriptor = FetchDescriptor<AlertPreferenceRecord>(
            sortBy: [SortDescriptor(\.key)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func togglePreference(_ pref: AlertPreferenceRecord) {
        pref.isEnabled.toggle()
        try? modelContext.save()
    }
}
