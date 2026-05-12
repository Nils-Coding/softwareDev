import SwiftUI

struct StatusBadge: View {
    let level: AlertLevel

    var body: some View {
        Text(level.rawValue)
            .font(SSTypography.caption)
            .foregroundStyle(.white)
            .padding(.horizontal, SSSpacing.xs)
            .padding(.vertical, SSSpacing.xxs)
            .background(SSColors.statusColor(for: level))
            .clipShape(Capsule())
            .accessibilityLabel("Priority: \(level.rawValue)")
    }
}

#Preview {
    HStack(spacing: SSSpacing.sm) {
        StatusBadge(level: .critical)
        StatusBadge(level: .warning)
        StatusBadge(level: .info)
        StatusBadge(level: .low)
    }
    .padding()
}
