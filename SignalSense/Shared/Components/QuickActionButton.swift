import SwiftUI

struct QuickActionButton: View {
    let title: String
    let sfSymbol: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: SSSpacing.xs) {
                Image(systemName: sfSymbol)
                    .font(.title2)
                    .foregroundStyle(color)
                    .frame(width: 52, height: 52)
                    .background(color.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: SSRadius.md, style: .continuous))
                Text(title)
                    .font(SSTypography.caption)
                    .foregroundStyle(SSColors.textSecondary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

#Preview {
    HStack(spacing: SSSpacing.xl) {
        QuickActionButton(title: "Sounds", sfSymbol: "waveform", color: .accentColor) {}
        QuickActionButton(title: "Alerts", sfSymbol: "bell.fill", color: SSColors.warning) {}
        QuickActionButton(title: "Settings", sfSymbol: "gearshape.fill", color: SSColors.textSecondary) {}
    }
    .padding()
}
