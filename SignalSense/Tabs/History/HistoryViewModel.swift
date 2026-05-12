import Foundation

@Observable
final class HistoryViewModel {
    var selectedFilter: HistoryFilter = .all

    enum HistoryFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case critical = "Critical"
        case household = "Household"
        case people = "People"

        var id: String { rawValue }
    }

    func filteredEvents(from events: [SoundEventRecord]) -> [SoundEventRecord] {
        switch selectedFilter {
        case .all:
            return events
        case .critical:
            return events.filter { $0.alertLevel == .critical }
        case .household:
            let householdIDs: Set<String> = ["doorbell", "knocking", "running_water", "alarm_clock", "appliance"]
            return events.filter { householdIDs.contains($0.categoryID) }
        case .people:
            let peopleIDs: Set<String> = ["baby_crying", "screaming", "speech"]
            return events.filter { peopleIDs.contains($0.categoryID) }
        }
    }

    func groupedEvents(from events: [SoundEventRecord]) -> [(String, [SoundEventRecord])] {
        let calendar = Calendar.current
        let filteredEvents = filteredEvents(from: events)
        let grouped = Dictionary(grouping: filteredEvents) { event -> String in
            if calendar.isDateInToday(event.timestamp) {
                return "Today"
            } else if calendar.isDateInYesterday(event.timestamp) {
                return "Yesterday"
            } else {
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                return formatter.string(from: event.timestamp)
            }
        }

        let formatter = DateFormatter()
        formatter.dateStyle = .medium

        return grouped.sorted { a, b in
            switch (a.key, b.key) {
            case ("Today", "Today"), ("Yesterday", "Yesterday"):
                return false
            case ("Today", _):
                return true
            case (_, "Today"):
                return false
            case ("Yesterday", _):
                return true
            case (_, "Yesterday"):
                return false
            default:
                guard
                    let leftDate = formatter.date(from: a.key),
                    let rightDate = formatter.date(from: b.key)
                else {
                    return a.key > b.key
                }
                return leftDate > rightDate
            }
        }
    }
}
