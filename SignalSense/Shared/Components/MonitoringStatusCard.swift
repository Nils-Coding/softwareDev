import SwiftUI

struct MonitoringStatusCard: View {
    let isActive: Bool

    var body: some View {
        HStack(spacing: SSSpacing.md) {
            statusIcon
            VStack(alignment: .leading, spacing: SSSpacing.xxs) {
                Text(isActive ? "Monitoring Active" : "Monitoring Paused")
                    .font(SSTypography.headline)
                    .foregroundStyle(SSColors.textPrimary)
                Text(isActive ? "Listening for important sounds" : "Sound detection is paused")
                    .font(SSTypography.callout)
                    .foregroundStyle(SSColors.textSecondary)
            }
            Spacer()
        }
        .ssCard(padding: SSSpacing.lg)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(isActive ? "Monitoring is active. Listening for important sounds." : "Monitoring is paused.")
    }

    private var statusIcon: some View {
        ZStack {
            Circle()
                .fill(isActive ? SSColors.success.opacity(0.15) : SSColors.textTertiary.opacity(0.15))
                .frame(width: 48, height: 48)
            Image(systemName: isActive ? "waveform.circle.fill" : "pause.circle.fill")
                .font(.title)
                .foregroundStyle(isActive ? SSColors.success : SSColors.textTertiary)
        }
    }
}

#Preview {
    VStack(spacing: SSSpacing.md) {
        MonitoringStatusCard(isActive: true)
        MonitoringStatusCard(isActive: false)
    }
    .padding()
}
