import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \SoundEventRecord.timestamp, order: .reverse) private var events: [SoundEventRecord]
    @State private var viewModel = HistoryViewModel()

    var body: some View {
        let groupedEvents = viewModel.groupedEvents(from: events)

        NavigationStack {
            List {
                filterBar(viewModel: viewModel)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)

                if groupedEvents.isEmpty {
                    emptyState
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(groupedEvents, id: \.0) { group, events in
                        Section(group) {
                            ForEach(events) { event in
                                SoundEventRow(event: event)
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No History Yet", systemImage: "clock.arrow.trianglehead.counterclockwise.rotate.90")
        } description: {
            Text("Detected sounds will appear here after monitoring records an event.")
        }
    }

    private func filterBar(viewModel: HistoryViewModel) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(HistoryViewModel.HistoryFilter.allCases) { filter in
                    FilterChip(
                        title: filter.rawValue,
                        isSelected: viewModel.selectedFilter == filter
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            viewModel.selectedFilter = filter
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
}

private struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.callout.weight(.medium))
                .foregroundStyle(isSelected ? .white : .secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.accentColor : Color(.secondarySystemGroupedBackground))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title) filter")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    HistoryView()
        .modelContainer(for: [SoundEventRecord.self, SoundCategoryRecord.self, AlertPreferenceRecord.self], inMemory: true)
}
