import SwiftUI
import SwiftData

struct SoundsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: SoundsViewModel?

    var body: some View {
        NavigationStack {
            Group {
                if let viewModel {
                    List {
                        ForEach(AlertLevel.allCases.sorted { $0.sortOrder < $1.sortOrder }) { level in
                            let items = viewModel.categoriesByLevel(level)
                            if !items.isEmpty {
                                Section {
                                    ForEach(items) { category in
                                        Label {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(category.displayName)
                                                    Text(category.shortDescription)
                                                        .font(.footnote)
                                                        .foregroundStyle(.secondary)
                                                }
                                                Spacer()
                                                Toggle("", isOn: Binding(
                                                    get: { category.isEnabled },
                                                    set: { _ in viewModel.toggleCategory(category) }
                                                ))
                                                .labelsHidden()
                                            }
                                        } icon: {
                                            Image(systemName: category.sfSymbol)
                                                .foregroundStyle(SSColors.statusColor(for: category.alertLevel))
                                        }
                                        .accessibilityElement(children: .combine)
                                        .accessibilityLabel("\(category.displayName). \(category.shortDescription). \(category.isEnabled ? "Enabled" : "Disabled")")
                                    }
                                } header: {
                                    HStack(spacing: 4) {
                                        StatusBadge(level: level)
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("Sound Categories")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                if viewModel == nil {
                    viewModel = SoundsViewModel(modelContext: modelContext)
                }
            }
        }
    }
}

#Preview {
    SoundsView()
        .modelContainer(for: [SoundEventRecord.self, SoundCategoryRecord.self, AlertPreferenceRecord.self], inMemory: true)
}
