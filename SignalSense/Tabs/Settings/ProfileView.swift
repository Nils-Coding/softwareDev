import SwiftUI
import UIKit

struct ProfileView: View {
    let detectionService: SoundDetectionService

    var body: some View {
        NavigationStack {
            List {
                Section("Support") {
                    NavigationLink(destination: GettingStartedView()) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Getting Started Guide")
                                Text("Learn how SignalSense works")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "book.fill")
                                .foregroundStyle(Color.accentColor)
                        }
                    }

                    NavigationLink(destination: AlertPreferencesView()) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Alert Preferences")
                                Text("Visual flash, vibration, night mode")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "bell.badge.fill")
                                .foregroundStyle(Color.accentColor)
                        }
                    }

                    Button {
                        let address = "nils.scheland@gmail.com"
                        let subject = "SignalSense Feedback"
                        let urlString = "mailto:\(address)?subject=\(subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? subject)"
                        if let url = URL(string: urlString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label {
                            Text("Send Feedback")
                        } icon: {
                            Image(systemName: "envelope.fill")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .foregroundStyle(.primary)
                }

                Section("Accessibility") {
                    VStack(alignment: .leading, spacing: SSSpacing.sm) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Hearing Device Alerts")
                                    .font(.headline)
                                Text("If your Made for iPhone (MFi) or Bluetooth hearing aid is connected, SignalSense routes audio alerts directly to your device. Pair your hearing aid in Settings → Bluetooth.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        } icon: {
                            Image(systemName: "hearing.fill")
                                .foregroundStyle(Color.accentColor)
                        }

                        Button("Open Bluetooth Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .font(.subheadline)
                        .padding(.leading, 36)
                    }
                    .padding(.vertical, SSSpacing.xs)
                }

                Section("About") {
                    HStack {
                        Label("Version", systemImage: "info.circle")
                            .foregroundStyle(Color.accentColor)
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                            .foregroundStyle(.secondary)
                    }

                    NavigationLink(destination: PrivacyPolicyView()) {
                        Label("Privacy Policy", systemImage: "lock.shield.fill")
                            .foregroundStyle(Color.accentColor)
                    }
                }
                #if DEBUG
                Section("Diagnostics") {
                    NavigationLink {
                        DebugDetectionView(detectionService: detectionService)
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Detection Debug")
                                Text("Live spectrogram, predictions, verdict")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "waveform.badge.magnifyingglass")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                }
                #endif
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

#Preview {
    ProfileView(detectionService: SoundDetectionService())
}
