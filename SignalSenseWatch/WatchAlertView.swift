import SwiftUI

struct WatchAlertView: View {
    @EnvironmentObject private var receiver: WatchConnectivityReceiver

    var body: some View {
        VStack(spacing: 8) {
            if let alert = receiver.pendingAlert {
                Image(systemName: alert.icon)
                    .font(.system(size: 40))
                    .foregroundStyle(levelColor(alert.level))
                Text(alert.name)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                if alert.confidence > 0 {
                    Text("\(Int(alert.confidence * 100))% confidence")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button("Dismiss") {
                    receiver.dismissAlert()
                }
                .buttonStyle(.bordered)
                .tint(levelColor(alert.level))
            } else {
                Image(systemName: "ear.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("SignalSense")
                    .font(.headline)
                Text("Waiting for alerts")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }

    private func levelColor(_ level: String) -> Color {
        switch level {
        case "critical": return .red
        case "warning":  return .orange
        case "info":     return .blue
        default:         return .gray
        }
    }
}
