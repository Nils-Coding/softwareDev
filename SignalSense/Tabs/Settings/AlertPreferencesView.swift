import SwiftUI
import SwiftData

struct AlertPreferencesView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: SettingsViewModel?

    var body: some View {
        NavigationStack {
            Group {
                if let viewModel {
                    List {
                        alertPreviewSection

                        preferencesSection(viewModel: viewModel)
                    }
                    .listStyle(.insetGrouped)
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("Alert Preferences")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                if viewModel == nil {
                    viewModel = SettingsViewModel(modelContext: modelContext)
                }
            }
        }
    }

    private var alertPreviewSection: some View {
        Section {
            Label {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Doorbell Detected")
                            .font(.body.weight(.medium))
                        Text("Just now · High confidence")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    StatusBadge(level: .warning)
                }
            } icon: {
                Image(systemName: "bell.badge.fill")
                    .foregroundStyle(SSColors.warning)
            }
        } footer: {
            Text("Preview of how alerts appear")
        }
    }

    private func preferencesSection(viewModel: SettingsViewModel) -> some View {
        Section("Alert Options") {
            ForEach(viewModel.preferences) { pref in
                Toggle(isOn: Binding(
                    get: { pref.isEnabled },
                    set: { _ in viewModel.togglePreference(pref) }
                )) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pref.title)
                            Text(pref.subtitle)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: pref.sfSymbol)
                            .foregroundStyle(Color.accentColor)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(pref.title). \(pref.subtitle). \(pref.isEnabled ? "On" : "Off")")
            }
        }
    }
}

#Preview {
    AlertPreferencesView()
        .modelContainer(for: [SoundEventRecord.self, SoundCategoryRecord.self, AlertPreferenceRecord.self], inMemory: true)
}
