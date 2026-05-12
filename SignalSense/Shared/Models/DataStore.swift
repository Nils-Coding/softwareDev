import Foundation
import SwiftData

enum DataStore {

    static func seedDefaults(context: ModelContext) {
        seedCategories(context: context)
        seedAlertPreferences(context: context)
    }

    private static func seedCategories(context: ModelContext) {
        let descriptor = FetchDescriptor<SoundCategoryRecord>()
        let existing = (try? context.fetchCount(descriptor)) ?? 0
        guard existing == 0 else { return }

        let enabledByDefault: Set<String> = [
            "smoke_alarm", "glass_breaking", "siren", "gunshot", "explosion",
            "baby_crying", "screaming", "doorbell", "knocking", "car_alarm"
        ]

        for cat in SoundCategoryRegistry.allCategories {
            let record = SoundCategoryRecord(
                categoryID: cat.id,
                isEnabled: enabledByDefault.contains(cat.id)
            )
            context.insert(record)
        }
        try? context.save()
    }

    private static func seedAlertPreferences(context: ModelContext) {
        let defaults: [(key: String, title: String, subtitle: String, sfSymbol: String, isEnabled: Bool)] = [
            ("vibration", "Vibration Alerts", "Haptic feedback for detected sounds", "iphone.radiowaves.left.and.right", true),
            ("visual_flash", "Visual Flash", "Screen flash on critical alerts", "rectangle.fill", true),
            ("flashlight", "Flashlight Strobe", "Strobe the camera flash during alerts", "flashlight.on.fill", true),
            ("repeat_alerts", "Repeat Alerts", "Repeat until acknowledged", "repeat", false),
            ("night_mode", "Night Mode", "Reduced alerts from 10 PM to 7 AM", "moon.fill", true),
            ("apple_watch", "Apple Watch", "Mirror alerts to your watch", "applewatch", false),
            ("priority_only", "Priority Sounds Only", "Only alert for critical and warning sounds", "exclamationmark.shield.fill", false),
        ]

        let descriptor = FetchDescriptor<AlertPreferenceRecord>()
        let existing = (try? context.fetch(descriptor)) ?? []
        let existingKeys = Set(existing.map(\.key))

        for item in defaults where !existingKeys.contains(item.key) {
            let record = AlertPreferenceRecord(
                key: item.key,
                title: item.title,
                subtitle: item.subtitle,
                sfSymbol: item.sfSymbol,
                isEnabled: item.isEnabled
            )
            context.insert(record)
        }
        try? context.save()
    }
}
