import SwiftUI

struct SectionHeader: View {
    let title: String
    var action: String?
    var onAction: (() -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(SSTypography.headline)
                .foregroundStyle(SSColors.textPrimary)
            Spacer()
            if let action, let onAction {
                Button(action: onAction) {
                    Text(action)
                        .font(SSTypography.calloutMedium)
                        .foregroundStyle(Color.accentColor)
                }
                .accessibilityLabel(action)
            }
        }
    }
}

#Preview {
    SectionHeader(title: "Recent Sounds", action: "See All") {}
        .padding()
}
