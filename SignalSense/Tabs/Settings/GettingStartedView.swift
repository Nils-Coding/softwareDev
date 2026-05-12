import SwiftUI

struct GettingStartedView: View {
    var body: some View {
        List {
            Section {
                Label {
                    VStack(alignment: .leading, spacing: SSSpacing.xxs) {
                        Text("How SignalSense Works")
                            .font(.headline)
                        Text("Your microphone listens for important sounds directly on your device. It recognizes common environmental sounds and maps them to 16 alert categories with no internet required after setup.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "cpu.fill")
                        .foregroundStyle(Color.accentColor)
                }
            } header: {
                Text("Detection")
            }

            Section {
                alertLevelRow(
                    symbol: "flame.fill",
                    color: SSColors.critical,
                    level: "Critical",
                    description: "Smoke alarm, glass breaking, siren, gunshot, explosion. Immediate attention required."
                )
                alertLevelRow(
                    symbol: "exclamationmark.triangle.fill",
                    color: SSColors.warning,
                    level: "Warning",
                    description: "Baby crying, screaming, doorbell, knocking, car alarm. Quick awareness needed."
                )
                alertLevelRow(
                    symbol: "info.circle.fill",
                    color: .blue,
                    level: "Info",
                    description: "Dog barking, car horn, phone ringing, speech. Situational awareness."
                )
                alertLevelRow(
                    symbol: "checkmark.circle.fill",
                    color: SSColors.success,
                    level: "Low",
                    description: "Running water, appliances, music. Background awareness."
                )
            } header: {
                Text("Alert Levels")
            }

            Section {
                Label {
                    VStack(alignment: .leading, spacing: SSSpacing.xxs) {
                        Text("Customize Your Sounds")
                            .font(.headline)
                        Text("Open the Sounds tab to enable or disable individual sound categories. Only enabled categories generate alerts — disable anything you don't need.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(Color.accentColor)
                }
                Label {
                    VStack(alignment: .leading, spacing: SSSpacing.xxs) {
                        Text("Alert Preferences")
                            .font(.headline)
                        Text("In Settings → Alert Preferences, you can enable visual flash, vibration alerts, night mode (reduced alerts 10 PM–7 AM), and priority-only mode.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "bell.badge.fill")
                        .foregroundStyle(Color.accentColor)
                }
            } header: {
                Text("Customization")
            }

            Section {
                Label {
                    VStack(alignment: .leading, spacing: SSSpacing.xxs) {
                        Text("Background Monitoring")
                            .font(.headline)
                        Text("SignalSense continues monitoring when the app is in the background or the screen is off. The monitoring indicator in the status bar confirms it is active.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .foregroundStyle(SSColors.success)
                }
                Label {
                    VStack(alignment: .leading, spacing: SSSpacing.xxs) {
                        Text("Battery Tips")
                            .font(.headline)
                        Text("Continuous microphone use will increase battery drain. Enable only the sound categories you need, and consider Low Power Mode during extended monitoring sessions.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "battery.75percent")
                        .foregroundStyle(SSColors.warning)
                }
            } header: {
                Text("Background & Battery")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Getting Started")
        .navigationBarTitleDisplayMode(.large)
    }

    private func alertLevelRow(symbol: String, color: Color, level: String, description: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: SSSpacing.xxs) {
                Text(level)
                    .font(.headline)
                Text(description)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(color)
        }
    }
}

#Preview {
    NavigationStack {
        GettingStartedView()
    }
}
