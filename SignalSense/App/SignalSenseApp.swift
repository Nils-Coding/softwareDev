import SwiftUI
import SwiftData

@main
struct SignalSenseApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            let schema = Schema([
                SoundEventRecord.self,
                SoundCategoryRecord.self,
                AlertPreferenceRecord.self,
            ])
            let config = ModelConfiguration(schema: schema)
            modelContainer = try ModelContainer(for: schema, configurations: [config])

            let context = ModelContext(modelContainer)
            DataStore.seedDefaults(context: context)
        } catch {
            fatalError("Failed to create model container: \(error)")
        }

        SoundDetectionService.requestNotificationPermission()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }
}
