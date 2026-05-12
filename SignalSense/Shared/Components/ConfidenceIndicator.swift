import SwiftUI

struct ConfidenceIndicator: View {
    let value: Double
    var style: IndicatorStyle = .compact

    enum IndicatorStyle {
        case compact
        case expanded
    }

    var body: some View {
        switch style {
        case .compact:
            compactView
        case .expanded:
            expandedView
        }
    }

    private var compactView: some View {
        HStack(spacing: SSSpacing.xs) {
            Text("\(Int(value * 100))%")
                .font(SSTypography.calloutMedium)
                .foregroundStyle(color)
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
        }
        .accessibilityLabel("Confidence: \(Int(value * 100)) percent")
    }

    private var expandedView: some View {
        VStack(alignment: .leading, spacing: SSSpacing.xs) {
            HStack {
                Text("Confidence")
                    .font(SSTypography.footnote)
                    .foregroundStyle(SSColors.textSecondary)
                Spacer()
                Text("\(Int(value * 100))%")
                    .font(SSTypography.calloutMedium)
                    .foregroundStyle(color)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(SSColors.separator.opacity(0.3))
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(color)
                        .frame(width: geometry.size.width * value)
                }
            }
            .frame(height: 6)
        }
        .accessibilityLabel("Confidence: \(Int(value * 100)) percent")
    }

    private var color: Color {
        if value >= 0.85 { return SSColors.success }
        if value >= 0.6 { return SSColors.warning }
        return SSColors.critical
    }
}

#Preview {
    VStack(spacing: SSSpacing.xl) {
        ConfidenceIndicator(value: 0.94, style: .compact)
        ConfidenceIndicator(value: 0.72, style: .expanded)
            .frame(width: 200)
        ConfidenceIndicator(value: 0.45, style: .expanded)
            .frame(width: 200)
    }
    .padding()
}
